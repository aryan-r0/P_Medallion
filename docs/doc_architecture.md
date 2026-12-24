# Architecture

## What the project does

New York State publishes one file of hospital inpatient discharges per year, called SPARCS. This project copies four of those files (2021 to 2024, 8,561,184 discharges) into Databricks, cleans them into one consistent table, models them as a star schema and serves them through reports, a dashboard and a Genie agent.

## End to end flow

```mermaid
flowchart LR
  subgraph source["health.data.ny.gov (SODA2 API)"]
    s1["tg3i-cinn<br/>2021"]
    s2["5dtw-tffi<br/>2022"]
    s3["46xm-urtu<br/>2023"]
    s4["sf4k-39ay<br/>2024"]
  end

  subgraph bronze["bronze"]
    landing[("landing volume<br/>json.gz + manifest")]
    raw[("raw_discharge<br/>as published")]
  end

  subgraph silver["silver"]
    clean[("clean_discharge<br/>typed and consistent")]
  end

  subgraph gold["gold"]
    dim[("11 dim tables")]
    fact[("fact_discharge")]
    wide["view_discharge"]
    metric["metric_discharge<br/>27 measures"]
    report[("15 reports")]
    ai[("report_ai_driver<br/>report_ai_summary")]
  end

  subgraph serve["serve"]
    dashboard["dashboard_discharge"]
    genie["genie_discharge<br/>chatbot"]
  end

  subgraph audit["audit"]
    load[("log_load")]
    quality[("log_quality")]
  end

  s1 & s2 & s3 & s4 --> landing --> raw --> clean
  clean --> dim & fact
  dim & fact --> wide --> metric --> report
  wide --> report
  report --> ai
  wide --> ai
  report & ai --> dashboard
  metric & report & ai --> genie
  dashboard <-- Ask Genie --> genie
  raw --> load
  clean --> quality
  fact --> quality
```

## Layers

| Layer | Object | What it holds | What it never does |
|---|---|---|---|
| Landing | volume `bronze.landing` | The exact API response, compressed, one folder per load, with a `manifest.json` that describes it | Change a value |
| Bronze | `bronze.raw_discharge` | Every published column as text, plus load metadata | Clean, cast or remove a row |
| Silver | `silver.clean_discharge` | One typed, consistent row per discharge, plus the added columns | Aggregate |
| Gold | `gold.dim_*`, `gold.fact_discharge`, `gold.view_discharge`, `gold.metric_discharge`, `gold.report_*` | The star schema, the measures and the reports | Hold a rule that belongs in silver |
| Audit | `audit.log_load`, `audit.log_quality` | One row per load and one row per quality check | Hold business data |

## Catalog layout

```
sparcs_dev | sparcs_prod
├── bronze
│   ├── landing                     volume
│   └── raw_discharge               table
├── silver
│   └── clean_discharge             table
├── gold
│   ├── dim_admission_type          table
│   ├── dim_benchmark               table
│   ├── dim_date                    table
│   ├── dim_diagnosis               table
│   ├── dim_disposition             table
│   ├── dim_drg                     table
│   ├── dim_facility                table
│   ├── dim_patient_profile         table
│   ├── dim_payer                   table
│   ├── dim_procedure               table
│   ├── dim_severity                table
│   ├── fact_discharge              table
│   ├── view_discharge              view
│   ├── metric_discharge            metric view
│   └── report_*                    15 tables and 2 views
└── audit
    ├── log_load                    table
    └── log_quality                 table
```

There is one catalog per environment. Development and production hold the same schemas and object names, so a script never changes between them. Only the `catalog` variable does.

## Folder layout

```
P_Medallion
├── databricks.yml                  bundle, variables and the dev and prod targets
├── resources
│   ├── job_discharge.yml           the pipeline
│   ├── dashboard_discharge.yml     the dashboard resource
│   └── genie_discharge.yml         the Genie agent
├── src
│   ├── setup                       catalog, schemas, volume, tables
│   ├── landing                     API to volume
│   ├── bronze                      volume to raw table
│   ├── silver                      raw table to clean table
│   ├── gold                        dimensions, fact, wide view, metric view
│   ├── report                      one file per report
│   ├── quality                     silver and gold checks
│   └── dashboard                   dashboard definition
├── tests                           pipeline and dashboard tests that run on a laptop
└── docs                            this documentation
```

One file builds one object, and the file, the object and the job task share the same name. To change `gold.dim_payer`, open `src/gold/dim_payer.sql`.

## Job

`job_discharge` runs on the first day of every month at 06:00 in Asia/Kolkata. It has 39 tasks and uses serverless compute for the Python steps and a SQL warehouse for everything else.

```mermaid
flowchart LR
  setup_catalog --> setup_table --> land["land_discharge<br/>4 datasets in parallel"] --> raw_discharge --> clean_discharge --> check_silver
  check_silver --> dims["11 dim_* tasks<br/>in parallel"] --> fact_discharge --> view_discharge --> metric_discharge --> check_gold --> reports["12 report_* tasks<br/>in parallel"] --> report_facility --> report_action --> check_ai{"check_ai<br/>is_ai_enabled?"}
  setup_table --> report_guide
  check_ai -- true --> report_ai_driver & report_ai_summary
```

| Rule | Why |
|---|---|
| `max_concurrent_runs` is 1 | Two runs can never write the same table at the same time |
| `land_discharge` retries twice, one minute apart | The public API is outside our control |
| `check_silver` runs before any gold task | Bad data stops before it reaches a report |
| `check_gold` runs before the reports | A broken key or a total that does not match silver stops the run, and the reports keep the last good version |
| `report_action` runs after the other reports | It reads them and turns them into decisions |
| `check_ai` reads the variable `is_ai_enabled` | AI functions are not available in every region. When the variable is `"false"`, the job skips the two AI reports and everything else still works |
| Nothing depends on the AI tasks | A problem with a model can never stop or change a number. The dashboard then keeps the last AI text |
| The schedule is paused in the dev target | Databricks development mode does this automatically |

## Naming convention

Every name in the project follows the same rules.

| Rule | Example |
|---|---|
| Lower case words joined by underscores | `length_of_stay` |
| Singular nouns | `dim_facility`, not `dim_facilities` |
| Whole words, except abbreviations the publisher uses (`apr`, `ccsr`, `drg`, `mdc`) | `average_length_of_stay`, not `avg_los` |
| Published column names are kept as they are | `ccsr_diagnosis_code` |
| Objects, files and tasks are named `<kind>_<subject>` | `report_payer` in `src/report/report_payer.sql`, run by task `report_payer` |

Kinds:

| Prefix | Meaning |
|---|---|
| `setup_` | Creates empty objects |
| `land_` | Copies the source into the volume |
| `raw_` | Bronze table |
| `clean_` | Silver table |
| `dim_` | Dimension |
| `fact_` | Fact |
| `view_` | Fact joined to all of its dimensions |
| `metric_` | Metric view with the measures |
| `report_` | Report |
| `check_` | Quality checks |
| `log_` | Audit table |
| `job_`, `dashboard_`, `genie_` | Databricks resources |
| `doc_`, `test_` | Documentation and tests |

Columns:

| Pattern | Meaning |
|---|---|
| `*_key` | Surrogate key that joins a fact to a dimension |
| `*_id` | Identifier from the source or a synthetic identifier |
| `*_code`, `*_description` | A classification code and its label |
| `*_date`, `*_date_key` | A date, and the same date as a `yyyyMMdd` number |
| `*_at` | A timestamp |
| `*_group` | A coarser grouping of another column |
| `*_minimum`, `*_maximum` | The bounds of a range |
| `is_*` | True or false |
| `*_count`, `total_*`, `average_*`, `*_rate`, `*_ratio`, `*_index` | Measures |
| `*_gap` | The amount above the regional average, never below zero |
| `*_change` | This year minus last year |
| `region_expected_*`, `state_expected_*` | What the same case costs, stays or risks on average in the region or the state |

## Design decisions

| Decision | Reason |
|---|---|
| One bronze table for all four datasets | The files share 31 of 33 columns, and the two that were renamed in 2024 are kept side by side |
| Full dimensions, incremental fact | The largest dimension has 113,169 rows and rebuilds in seconds. The fact has 8.5 million and is merged |
| Surrogate keys are hashes of the business key | The fact can compute its keys without looking up a dimension, and a rebuild gives the same key every time |
| Measures live in one metric view | The state reports and Genie use the same definition. The hospital reports hold sums instead of averages, so the dashboard can add them up for any region or hospital and still be right |
| Expected values live in a dimension | A hospital, a region, a service or a group of patients can all be compared with the same expected value |
| Reports are tables | The dashboard reads small tables with at most 52,019 rows instead of 8.5 million, so a page opens quickly and costs little. `report_load` and `report_quality` stay views, so a failed check shows at once |
| A language model writes text, it never calculates | A model can be wrong about a number. Every fact in an AI text is calculated in SQL first and handed to the model as a finished sentence |
| AI texts are written once per run and stored | A page opens fast, everybody reads the same text, and the cost is six model calls per run instead of one per visitor |
| The chatbot is Genie, linked to the dashboard | It is part of Databricks, uses the permissions of the reader and shows the SQL behind every answer. An own chat app would be more code to maintain |
| Everything the chatbot must know is a table | `report_guide` explains every page, chart, word and report, so Genie looks an explanation up instead of guessing it |
| No forecast | Four yearly points are too few, and the months are synthetic. The dashboard shows a straight trend line and says that it is not a forecast |
| SQL for everything that is a transformation | SQL is the shortest form and most people can change it. Python is only used to call the API, read the volume and create the metric view from its definition file |
| Lookup labels such as `Not Applicable` replace blanks in dimension columns | Every fact row joins to every dimension, and a filter never loses rows silently |

# Architecture

## What the project does

New York State publishes one file of hospital inpatient discharges per year, called SPARCS. This project copies four of those files (2021 to 2024, 8,561,184 discharges) into Databricks, cleans them into one consistent table, models them as a star schema and serves them through reports, a dashboard and a chatbot.

## End to end flow

```mermaid
---
config:
  theme: base
  look: classic
  themeVariables:
    useGradient: false
    dropShadow: none
    fontSize: 16px
    primaryColor: "#edf4fd"
    primaryTextColor: "#1b1f23"
    primaryBorderColor: "#257de0"
    lineColor: "#257de0"
    clusterBkg: "#edf4fd"
    clusterBorder: "#8fbcf0"
    titleColor: "#1b4f96"
    edgeLabelBackground: "#ffffff"
  flowchart:
    diagramPadding: 90
---
flowchart LR
  source["<b>health.data.ny.gov</b><br/>2021: tg3i-cinn<br/>2022: 5dtw-tffi<br/>2023: 46xm-urtu<br/>2024: sf4k-39ay"]
  bronze["<b>Bronze</b><br/>landing<br/>raw_discharge<br/>log_load"]
  silver["<b>Silver</b><br/>clean_discharge<br/>log_quality"]
  gold["<b>Gold</b><br/>11 dimensions<br/>fact_discharge<br/>view_discharge<br/>metric_discharge<br/>17 reports<br/>log_quality"]
  dashboard["Hospital Discharge<br/>Dashboard"]
  genie["Hospital Discharge<br/>Assistant"]

  source --> bronze --> silver --> gold --> dashboard
  gold --> genie
  dashboard <-- "Ask Genie" --> genie

  classDef open fill:#257de0,stroke:#257de0,color:#ffffff
  class source,dashboard,genie open
```

The [complete data model](doc_data_model.md#complete-data-model) shows every object.

## Layers

Every layer has one notebook and one schema. A notebook only writes to its own schema and only reads from the layers before it.

| Layer | Object | What it holds | What it never does |
|---|---|---|---|
| Landing | volume `bronze.landing` | The exact API response, compressed, one folder per load, with a `manifest.json` that describes it | Change a value |
| Bronze | `bronze.raw_discharge` | Every published column as text, plus load metadata | Clean, cast or remove a row |
| Silver | `silver.clean_discharge` | One typed, consistent row per discharge, plus the added columns | Aggregate |
| Gold | `gold.dim_*`, `gold.fact_discharge`, `gold.view_discharge`, `gold.metric_discharge`, `gold.report_*` | The star schema, the measures and the reports | Hold a rule that belongs in silver |

## Catalog layout

```
sparcs_dev
├── bronze
│   ├── landing                     volume
│   ├── raw_discharge               table
│   └── log_load                    table
├── silver
│   ├── clean_discharge             table
│   └── log_quality                 table
└── gold
    ├── dim_*                       11 tables
    ├── fact_discharge              table
    ├── view_discharge              view
    ├── metric_discharge            metric view
    ├── log_quality                 table
    └── report_*                    15 tables and 2 views
```

The name of the catalog is the box `catalog` at the top of `run_discharge`. Every notebook, the dashboard and the chatbot use it, so another name gives a second, separate copy of everything.

## Folder layout

```
P_Medallion
├── src
│   ├── run_discharge.ipynb         runs everything in order
│   ├── bronze_discharge.ipynb      API to raw table
│   ├── silver_discharge.ipynb      raw table to clean table, with checks
│   ├── gold_discharge.ipynb        star schema, measures, checks and reports
│   ├── dashboard_discharge.json    definition of the dashboard
│   └── genie_discharge.json        definition of the chatbot
├── tests                           automatic tests
└── docs                            this documentation
```

Databricks only needs the folder `src`. `P_Medallion.zip` holds its six files.

## Notebooks

Each cell builds one object and has the name of that object as its title. To change `gold.dim_payer`, open the gold notebook and go to the cell `dim_payer`. A cell holds both the definition of its table and the query that fills it.

| Notebook | Cells, in order | What it does |
|---|---|---|
| `run_discharge` | `parameter`, `definition`, `bronze_discharge`, `silver_discharge`, `gold_discharge`, `genie_discharge`, `dashboard_discharge` | Runs the three layers, then creates the chatbot and the dashboard |
| `bronze_discharge` | `parameter`, `setup`, `land_function`, `land_discharge`, `raw_function`, `raw_discharge` | Creates the catalog, the volume and the bronze tables, downloads what is new and merges it |
| `silver_discharge` | `parameter`, `clean_discharge`, `check_silver` | Cleans the new rows and checks the result |
| `gold_discharge` | `parameter`, `setup`, 11 `dim_*`, `fact_discharge`, `view_discharge`, `metric_discharge`, `check_gold`, 15 `report_*`, `report_ai`, `is_ai_enabled`, `report_ai_driver`, `report_ai_summary` | Builds the star schema and the measures, checks them, and then builds the reports |

The dashboard and the chatbot are not notebooks. Databricks needs a definition for each of them, and `run_discharge` creates them from the two `.json` files.

## The run

```mermaid
---
config:
  theme: base
  look: classic
  themeVariables:
    useGradient: false
    dropShadow: none
    fontSize: 16px
    primaryColor: "#edf4fd"
    primaryTextColor: "#1b1f23"
    primaryBorderColor: "#257de0"
    lineColor: "#257de0"
    clusterBkg: "#edf4fd"
    clusterBorder: "#8fbcf0"
    titleColor: "#1b4f96"
    edgeLabelBackground: "#ffffff"
  flowchart:
    diagramPadding: 90
---
flowchart LR
  bronze_discharge --> silver_discharge --> gold_discharge --> genie_discharge --> dashboard_discharge
```

| Rule | Why |
|---|---|
| One notebook runs everything | There is one button to click, and one notebook to schedule |
| The four files are downloaded in parallel | They do not depend on each other |
| `check_silver` is the last cell of silver | A failed check stops the run, so bad data never reaches gold |
| `check_gold` runs before the reports | A broken key or a total that does not match silver stops the notebook, and the reports keep the last good version |
| `report_action` runs after the reports it reads | It turns them into decisions |
| The AI cells come last in gold | A problem with a model can never stop or change a number. The dashboard then keeps the last AI text |
| Gold runs again without AI when it fails with AI | AI functions are not available in every workspace. Everything else still works |
| The dashboard and the chatbot are only created when they are missing | Changes you make to them in Databricks are never overwritten |
| The dashboard comes after the chatbot | "Ask Genie" needs the id of the chatbot. When the chatbot cannot be created, the dashboard is still built |
| Every cell can run again | Tables are merged or replaced, so running everything again is always safe |

| Parameter | Default | Meaning |
|---|---|---|
| `catalog` | `sparcs_dev` | Where everything is built |
| `is_landing_enabled` | `true` | Set to `false` to load only the files that are already in the volume |
| `is_ai_enabled` | `true` | Set to `false` to skip the two AI reports |

## Naming convention

Every name in the project follows the same rules.

| Rule | Example |
|---|---|
| Lower case words joined by underscores | `length_of_stay` |
| Singular nouns | `dim_facility`, not `dim_facilities` |
| Whole words, except abbreviations the publisher uses (`apr`, `ccsr`, `drg`, `mdc`) | `average_length_of_stay`, not `avg_los` |
| Published column names are kept as they are | `ccsr_diagnosis_code` |
| Files are named `<layer or kind>_<subject>` | `gold_discharge.ipynb`, `dashboard_discharge.json` |
| Objects and cells are named `<kind>_<subject>` | `gold.report_payer` is built by the cell `report_payer` |

Names that a reader sees are written in plain words: the dashboard is Hospital Discharge Dashboard, the chatbot is Hospital Discharge Assistant, and every page is called `<subject> Overview`.

Kinds:

| Prefix | Meaning |
|---|---|
| `bronze_`, `silver_`, `gold_` | Notebook of a layer |
| `run_` | Notebook that runs the others |
| `land_` | Copies the source into the volume |
| `raw_` | Bronze table |
| `clean_` | Silver table |
| `dim_` | Dimension |
| `fact_` | Fact |
| `view_` | Fact joined to all of its dimensions |
| `metric_` | Metric view with the measures |
| `report_` | Report |
| `check_` | Quality checks |
| `log_` | Table with one row per load or per check |
| `dashboard_`, `genie_` | Definition of the dashboard and the chatbot |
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
| One notebook per layer | Three files are easy to find, read and run by hand. The price is that dimensions and reports are built one after the other instead of at the same time, which matters little for a monthly run |
| Import and run, with nothing to install | The whole project is six files that one notebook turns into tables, a dashboard and a chatbot. It needs no command line and no local work |
| Logs live in the layer that writes them | Three layers, three schemas. Nobody has to learn a fourth one |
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
| SQL for everything that is a transformation | SQL is the shortest form and most people can change it. Python is only used to call the API, read the volume and pass the catalog name to the metric view |
| Lookup labels such as `Not Applicable` replace blanks in dimension columns | Every fact row joins to every dimension, and a filter never loses rows silently |

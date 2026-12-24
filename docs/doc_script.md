# Script walkthrough

The scripts have no comments, so this document explains them. It follows the four notebooks cell by cell: what each cell reads, what it writes, how it works and why it is written that way. Read it next to the notebook.

## How the scripts are built

| Rule | What it means for you |
|---|---|
| One cell builds one object | The title of the cell is the name of the object. To change `gold.dim_payer`, go to the cell `dim_payer` |
| A cell holds the table and the query that fills it | You see the columns and the rules in one place |
| SQL for data, Python for everything else | A cell that starts with `%sql` is SQL. Python calls the API, reads the volume, starts the notebooks and creates the dashboard |
| Every cell can run again | Tables are created only when they are missing, and rows are merged or replaced |
| The order of the cells matters | A cell only reads objects from cells above it or from the layer before |
| Names are never shortened | A name in the code is the same name you see in Catalog Explorer, in this documentation and in Genie |

| File | Cells | Reads | Writes |
|---|---|---|---|
| `run_discharge.ipynb` | 7 | The two `.json` files | The dashboard and the chatbot |
| `bronze_discharge.ipynb` | 6 | The API | Volume `landing`, `bronze.raw_discharge`, `bronze.log_load` |
| `silver_discharge.ipynb` | 3 | `bronze` | `silver.clean_discharge`, `silver.log_quality` |
| `gold_discharge.ipynb` | 36 | `silver`, and the two logs | Everything in `gold` |

## Notebook run_discharge

It starts the other notebooks and creates what is not a table.

| Cell | What it does | Why it is written this way |
|---|---|---|
| `parameter` | Shows three boxes at the top of the notebook and reads them: `catalog`, `is_landing_enabled`, `is_ai_enabled` | A widget has a default, so **Run all** works without typing anything. All three are text, so a switch is compared with `"true"` |
| `definition` | Finds its own folder, reads the two `.json` files, replaces `sparcs_dev` with your catalog, connects to the workspace and takes the first SQL warehouse | `/Workspace` is removed and added again because the path of a notebook comes with or without it. The warehouse is needed by the dashboard and by Genie |
| `bronze_discharge` | Runs the bronze notebook and passes `catalog` and `is_landing_enabled` | The `0` means no time limit, because the first download is long |
| `silver_discharge` | Runs the silver notebook | An error in it stops the run here |
| `gold_discharge` | Runs the gold notebook. When it fails with AI switched on, it prints the reason and runs gold once more without AI | AI functions are missing in some regions. An error that has another cause fails the second time too, so it is not hidden |
| `genie_discharge` | Looks for a Genie space with the title `Hospital Discharge Assistant`. When there is none, it creates one from `genie_discharge.json`. Then it writes the id of the space into the dashboard definition | It uses the REST address `/api/2.0/genie/spaces`. Any error is printed and not raised, because the dashboard also works without the chatbot |
| `dashboard_discharge` | Checks if the dashboard file exists in the folder. When it does not, it imports the definition, publishes the dashboard with the warehouse and prints where to find it | `NotFound` is the only error it expects. An existing dashboard is never touched, so your changes stay |

## Notebook bronze_discharge

It downloads what is new and stores it exactly as published.

### Cell parameter

Reads the boxes, creates the catalog when it is missing and makes it the current one. `IDENTIFIER(:catalog)` puts a parameter where SQL expects a name. This is safer than building the statement from text. `LANDING_PATH` is the folder of the volume.

### Cell setup

Creates the schema, the volume `landing`, `bronze.log_load` with one row for each load, and `bronze.raw_discharge`. All published columns are `STRING`, because the four files write the same number in different ways.

| Columns of `raw_discharge` | Where they come from |
|---|---|
| `source_dataset_id`, `source_row_id`, `source_row_version`, `source_created_at`, `source_updated_at` | The dataset and the four system columns of the API |
| `hospital_service_area` to `total_costs` | The 35 published columns, with their published names |
| `load_id`, `is_deleted`, `bronze_loaded_at` | Added by us |

### Cell land_function

Defines the download. Nothing runs yet.

| Function or constant | What it does |
|---|---|
| `BASE_URL` | The address of the API. The dataset id and `.json` are added to it |
| `DATASET_IDS` | The four files, from 2021 to 2024. Add an id here to add a year |
| `PAGE_SIZE` | 50,000 rows for each request |
| `create_session()` | Opens a connection that tries again up to six times, waiting longer each time, when the API is busy (429) or has an error (500, 502, 503, 504) |
| `query(session, dataset_id, **clauses)` | Sends one request. `where=...` becomes `$where=...`, which is how the API names its clauses. It fails on any error answer |
| `get_source_state(session, dataset_id)` | Asks the source for its number of rows and its latest change |
| `count_rows(session, dataset_id, where)` | Counts the rows that match a condition, without downloading them |
| `get_last_load(dataset_path)` | Reads the newest `manifest.json` of a dataset. Load ids start with the time, so sorting them by name sorts them by age |
| `plan_load(...)` | Decides between `full`, `incremental` and `skip`, see below |
| `land_pages(...)` | Downloads page after page and writes each answer to `part_00000.json.gz`, `part_00001.json.gz` and so on |
| `land_discharge(dataset_id)` | Puts the steps together: read the state, plan, download, compare, write the manifest |

`plan_load` asks four questions in this order:

| Question | Answer yes | What it returns |
|---|---|---|
| Is there no earlier load? | Everything is new | `full`, all rows |
| Are the number of rows and the latest change the same as last time? | Nothing happened | `skip`, no rows |
| Are there fewer rows from before the last load than there were then? | The source removed rows | `full`, all rows |
| None of these | Rows were added or changed | `incremental`, the rows with a later `:updated_at` |

`land_pages` does not use page numbers. It sorts by `:id` and asks for the rows after the last id it has seen. A row that is added during the download can therefore not shift the pages.

`land_discharge` writes the manifest last. Before that it compares the number of rows and asks the source for its state again. If anything differs, it raises an error and leaves a folder without a manifest, which every later step ignores.

### Cell land_discharge

Runs `land_discharge` for the four datasets at the same time. The threads only wait for the network, so they do not slow each other down. `list(...)` around `executor.map` is needed: without it, an error in a thread would stay unseen. When `is_landing_enabled` is not `true`, the cell does nothing and the notebook loads the files that are already in the volume.

### Cell raw_function

Defines how files become table rows.

| Function or constant | What it does |
|---|---|
| `METADATA_COLUMNS` | Gives the four system columns, such as `:id`, a normal name |
| `MERGE_LOAD` | Compares the new rows with `raw_discharge` on dataset and row id. A row with another version is updated, a row that was marked as deleted comes back, and an unknown row is inserted. `WITH SCHEMA EVOLUTION` adds a column that the publisher adds |
| `DELETE_MISSING` | Is added to the merge on a full load only. Rows of this dataset that are not in the file get `is_deleted = true` |
| `get_pending_manifests()` | Lists the manifests that are not yet in `log_load`, oldest first |
| `read_load(manifest)` | Reads the files of one load as text. `primitivesAsString` stops Spark from guessing types. The union with an empty copy of `raw_discharge` puts the columns in the right order and fills missing ones with null |
| `load_raw_discharge(manifest)` | Merges one load, compares the number of active rows with the source, and only then writes the row in `log_load` |

A load that fails is not in `log_load`, so the next run finds it again.

### Cell raw_discharge

Goes through the pending manifests and loads each one. On a run without news the list is empty and the cell ends at once.

## Notebook silver_discharge

It turns text into one clean, typed row for each stay.

### Cell clean_discharge

One `MERGE` with three steps inside. The rules and their row counts are in [transformation](doc_transformation.md#silver).

| Step | What it does |
|---|---|
| `changed` | Takes the bronze rows that are newer than the newest row in silver and prepares four helper columns: `row_hash`, `length_of_stay_days`, `first_day_of_year` and `is_facility_redacted` |
| `dated` | Calculates `synthetic_discharge_date` from the hash. The remainder of the hash divided by the days of the year picks a day, so the same row always gets the same day |
| Last `SELECT` | Applies every cleaning rule and names the columns as in the table |
| `MERGE` | Updates the stay when its `discharge_id` exists and inserts it when it does not |

| Expression | Meaning |
|---|---|
| `coalesce(max(bronze_loaded_at), TIMESTAMP '1900-01-01')` | The watermark. On the first run silver is empty, and the old date makes every row new |
| `sha2(concat(source_dataset_id, source_row_id), 256)` | A fingerprint of the row, always the same for the same row. The first 16 characters become `DIS-2024-...`, the last 16 become `PAT-...` |
| `date_sub(synthetic_discharge_date, length_of_stay_days - 1)` | The admission date. A stay of one day starts and ends on the same day |
| `CASE WHEN is_facility_redacted ...` | All hospital columns of a hidden hospital get the same label, so they count as one group |
| `coalesce(zip_code_3_digits, zip_code, ...)` | The 2024 file uses another column name for the same value |
| `CAST(nullif(birth_weight, 'UNKN') AS INT)` | Turns the word for unknown into null before the cast |

Rows with `is_deleted = true` are kept in silver, so the deletion can travel to gold.

### Cell check_silver

Creates `silver.log_quality`, writes one row for each of the 15 checks and stops the run when a critical one failed.

- `count_if(...)` counts the rows that break a rule. All 15 are counted in one pass over the table.
- `stack(15, ...)` turns the 15 results from one long row into 15 rows. When you add a check, raise the 15.
- `IS DISTINCT FROM` compares like `<>`, but it also finds a null.
- `assert_true(...)` raises an error with the names of the failed checks. It only looks at the latest run.

## Notebook gold_discharge

It builds the star schema, the measures, the checks and the reports.

### Cells parameter and setup

They read the boxes, choose the catalog and create the schema `gold`.

### The dimensions

Eleven cells with the same pattern: create the table when it is missing, then replace all rows with `INSERT OVERWRITE ... BY NAME`. `BY NAME` matches columns by name, so their order does not matter.

| Cell | One row for each | What is special |
|---|---|---|
| `dim_date` | Day from 1 January of the first admission to 31 December of the last discharge | `sequence` makes the days and `explode` turns them into rows. The key is the date as a number, such as 20240131 |
| `dim_facility` | Hospital, certificate and county | `max_by(facility_name, discharge_year) OVER (...)` gives every year the latest name of the hospital |
| `dim_patient_profile` | Combination of age group, gender, race, ethnicity and ZIP prefix | `regexp_extract` reads the youngest and the oldest age from the text `30-49` |
| `dim_admission_type` | Admission type and emergency indicator | `Y` becomes true in `is_emergency_department` |
| `dim_disposition` | Disposition | A `CASE` puts the 19 published values into 8 groups. A new value falls into `Other` |
| `dim_diagnosis`, `dim_procedure` | Code | `max_by` keeps the latest text of a code |
| `dim_drg` | DRG and major diagnostic category | A `CASE` gives each of the 26 categories a plain name, `service_line` |
| `dim_severity` | Severity and risk of mortality | `is_severe` is true for `Major` and `Extreme` |
| `dim_payer` | Payer | `explode(array(...))` stacks the three payer columns, so one dimension serves all three roles |
| `dim_benchmark` | Year, region, DRG, category, severity and risk | `peer` adds up the stays of each kind of case in a region. The window `state` adds up the same kind of case over all regions. Dividing by the number of stays gives the expected values |

**The most important rule in this notebook:** a key is `xxhash64` of the columns that define a row, for example `xxhash64(apr_drg_code, apr_mdc_code)`. The fact calculates the same hash from the same columns in the same order. If you change one side, change the other. `check_gold` stops the run when they differ.

### Cell fact_discharge

Creates the fact with one primary key and 14 foreign keys, then merges the silver rows that are newer than the newest row in the fact.

| Part | Meaning |
|---|---|
| `CAST(date_format(...) AS INT)` | The date keys |
| `xxhash64(...)` | The other keys, calculated without looking up a dimension |
| `WHEN MATCHED AND source.is_deleted THEN DELETE` | A row that the publisher removed leaves the reports |
| `WHEN NOT MATCHED AND NOT source.is_deleted` | A removed row that was never loaded is not added |
| `RELY` on the primary keys | Tells the optimizer that the key is unique, so it can skip joins that a query does not need |

### Cell view_discharge

Joins the fact to all dimensions and gives every column its plain name. `dim_date` is joined twice and `dim_payer` three times. The joins are `LEFT JOIN`, so a stay could never disappear, and the check on the keys proves that every join finds its row. Every report starts here or at the metric view.

### Cell metric_discharge

Creates the metric view with 32 columns to group by and 27 measures. It is the only object written in YAML.

| Part of the YAML | Meaning |
|---|---|
| `source` | The view it reads. It needs the full name with the catalog, which is why this cell is Python |
| `name` | The name in SQL |
| `expr` | The formula |
| `display_name`, `format` | What people see in a dashboard and in Genie |
| `synonyms` | Other words for the same thing, so Genie understands "stays" and "cases" |

The text is a Python f-string. Write `{{` and `}}` if you ever need a real brace in it.

### Cell check_gold

Writes 29 checks to `gold.log_quality` and stops the run when one fails. It runs before the reports, so wrong numbers never replace the last good reports.

| Checks | How they work |
|---|---|
| `row_count_matches_silver`, `measures_match_silver` | Read the totals once from silver and once through the metric view, and compare them |
| `*_is_unique` | All rows minus distinct keys must be zero |
| `*_key_exists` | `ANTI JOIN` returns the fact rows without a partner in the dimension. There must be none |
| `expected_values_match_fact` | The expected costs of all stays must add up to the real costs, so both indexes of the whole state must be 1 |

### The reports

Each cell replaces its table with `CREATE OR REPLACE TABLE ... AS`. What the reports mean is in [reports](doc_report.md#how-each-report-is-calculated). This is how the queries work:

| Cell | Steps in the query |
|---|---|
| `report_quality` | A view. The latest checks of silver and gold, one under the other |
| `report_load` | A view. `log_load` with the year of each dataset, which it reads from silver |
| `report_scorecard` | `yearly` reads ten measures. `long` uses `stack` to turn them into ten rows with a name, a unit and a good direction. `compared` finds last year with `lag`. The last `CASE` gives the status |
| `report_cost_driver` | See below |
| `report_high_cost` | `percent_rank` sorts the stays of a year by costs. A `CASE` cuts them at 1, 5 and 20 percent |
| `report_payer` | Adds up by hospital and payer group |
| `report_service_line` | Adds up real and expected values by hospital and service. `is_costs_reliable` is true when the charges of the whole hospital are at least as high as its costs. `greatest(..., 0)` cuts a negative gap |
| `report_region` | Reads the `state_` indexes, and `lag` calculates the growth |
| `report_diagnosis` | Reads the metric view and calculates shares of the year with `sum(...) OVER year` |
| `report_patient_group` | Adds up all combinations first, then `stack` writes each row under age, gender, race and payer. This reads the fact once instead of four times |
| `report_care_path` | Three `CASE` expressions give the payer, the kind of care and the place after the stay plain names |
| `report_patient_mix` | Adds up by age, gender, severity and way of arrival |
| `report_facility` | Adds up `report_service_line`, calculates averages and indexes, compares with last year, ranks the gaps and ends with the `CASE` for `focus_area` |
| `report_action` | One small query for each source report, then nine `SELECT` lines with `UNION ALL`. Each line builds one sentence from the numbers |
| `report_guide` | A fixed list of 85 rows |

`report_cost_driver` deserves a closer look. For each hospital and DRG it compares this year with last year. `previous` is last year with its year raised by one, so both years meet in one row. The `FULL JOIN` keeps a DRG that is new and one that disappeared. Then it changes one thing at a time:

| Value | Formula |
|---|---|
| Costs last year | Real costs of last year |
| Costs at the old average | Stays this year x average costs of the hospital last year |
| Costs at the old rate | Stays this year x old length of stay x old cost per day, for each DRG |
| Costs at the old price | Days this year x old cost per day, for each DRG |
| Costs this year | Real costs of this year |

The difference between each line and the one before is one reason: number of stays, type of cases, length of stay and cost per day. Because it is a chain, the four always add up to the whole change.

### The AI cells

| Cell | What it does |
|---|---|
| `report_ai` | Creates the two empty tables, so the dashboard works before the first AI text is written |
| `is_ai_enabled` | Leaves the notebook when the switch is not `true`. Everything after this cell needs AI |
| `report_ai_driver` | Hands the costs of the last two years to `ai_top_drivers` with five columns: region, service, payer, age and severity. It leaves out the row for all stays and makes the names readable |
| `report_ai_summary` | `fact` writes the numbers of each page as finished sentences. `page` joins them to one text for each page. `ai_gen` turns each text into three sentences with `\|` between them, and the dashboard splits them there |

Both use `INSERT OVERWRITE`, so the last good text stays when a model call fails.

## The two definition files

You normally change the dashboard and the chatbot in Databricks and not in these files. This is what they hold.

| Part of `dashboard_discharge.json` | Content |
|---|---|
| `datasets` | 24 queries. Each one reads the reports, never the fact |
| `pages` | Six pages and one page for the two filters. Each widget has a name, a position on a grid of 12 columns, the dataset it reads and its settings |
| `uiSettings` | The colour theme and the link to the chatbot. `run_discharge` adds the id here |

| Part of `genie_discharge.json` | Content |
|---|---|
| `config` | 10 sample questions |
| `data_sources` | The 17 reports and `metric_discharge`, with the columns whose values Genie should know |
| `instructions` | The rules for answers, and 21 example questions with SQL |
| `benchmarks` | 12 questions with the right SQL, to measure Genie |

Both files contain `sparcs_dev`. `run_discharge` replaces it with your catalog.

## What must change together

Most changes touch one cell. These touch more, and a test or a check tells you when you forget one, except in the lines marked "By eye".

| When you change | Change this too | What catches a mistake |
|---|---|---|
| The columns of a key in a dimension | The same hash in `fact_discharge` | `check_gold` |
| A column in `clean_discharge` | The table definition and the `SELECT` in the same cell. For a table that exists, also `ALTER TABLE` | The `MERGE` fails |
| The number of checks in `check_silver` | The first number of `stack` | The query fails |
| A name in `disposition_group` | `metric_discharge`, `report_service_line`, `report_patient_group`, `report_care_path` | By eye |
| The rule for a death, `Expired` | `dim_disposition` and `dim_benchmark` | `region_mortality_index` of the whole state is no longer 1 |
| A name in `service_line` | `report_care_path` | By eye |
| A name in `payer_group` | `report_care_path`, `report_ai_summary`, the dashboard | By eye |
| A name in `report_care_path` or in `cost_driver` | The dashboard, which sorts and colours by these names. For `cost_driver` also `report_action` and `report_guide` | By eye |
| A name in `focus_area` | The dashboard, `report_guide`, the instructions of Genie | By eye |
| A `measure_name` in `report_scorecard` | The dashboard datasets "Headline numbers" and "Growth since the first year" | By eye |
| The title of a page or a chart | `report_guide`. For a page also `report_ai_summary` | `test_guide_explains_every_page_and_chart` |
| A new report | `report_guide` and Genie | `test_chatbot_knows_every_report` |

## Examples

### Example 1: add a measure

You want the share of patients who leave for a hospice. In the cell `metric_discharge`, add these lines under `measures`:

```yaml
  - name: hospice_rate
    expr: try_divide(count_if(disposition_group = 'Hospice'), count(1))
    display_name: Hospice Rate
    format:
      type: percentage
      decimal_places:
        type: exact
        places: 1
    synonyms:
      - share sent to a hospice
```

Run the cells `parameter` and `metric_discharge`. The measure works at once, in SQL and in Genie:

```sql
SELECT
  discharge_year,
  measure(hospice_rate) AS hospice_rate
FROM sparcs_dev.gold.metric_discharge
GROUP BY ALL
ORDER BY discharge_year;
```

| `discharge_year` | `hospice_rate` |
|---|---|
| 2021 | 0.0103 |
| 2022 | 0.0101 |
| 2023 | 0.0099 |
| 2024 | 0.0096 |

### Example 2: add a report

You want a report about procedures. In the gold notebook, add a cell named `report_procedure` before `report_guide`:

```sql
CREATE OR REPLACE TABLE gold.report_procedure AS
SELECT
  discharge_year,
  ccsr_procedure_description,
  measure(discharge_count) AS discharge_count,
  measure(total_costs) AS total_costs,
  measure(average_costs) AS average_costs,
  measure(average_length_of_stay) AS average_length_of_stay
FROM gold.metric_discharge
WHERE ccsr_procedure_code <> 'Not Applicable'
GROUP BY ALL;
```

Start the cell with `%sql`. Then add one row to the cell `report_guide`:

```sql
('Report', 'report_procedure', 'Discharges and costs of every procedure', 'Which procedures cost the most?'),
```

Last, open the Genie space, choose **Configure** and add the new table, so the chatbot can use it.

### Example 3: add a cleaning rule

The publisher starts to write `Kings` as `Brooklyn`. In the cell `clean_discharge`, add one line to the `CASE` of `hospital_county`:

```sql
WHEN hospital_county = 'Brooklyn' THEN 'Kings'
```

New rows are cleaned with it at the next run. To clean the old rows too, [run again from bronze](doc_incremental_load.md#run-everything-again-from-bronze).

### Example 4: use a new column of the source

The publisher adds a column `hospital_type`. Bronze takes it by itself. To bring it to the reports:

1. Run `ALTER TABLE sparcs_dev.silver.clean_discharge ADD COLUMN hospital_type STRING;`.
2. In the cell `clean_discharge`, add `hospital_type STRING,` to the table and `hospital_type,` to the last `SELECT`.
3. Do the same for `gold.dim_facility`: `ALTER TABLE`, the table in the cell `dim_facility`, and both `SELECT` lists.
4. Add `facility.hospital_type,` to `view_discharge` and, if you want to group by it, a dimension in `metric_discharge`.
5. [Run again from bronze](doc_incremental_load.md#run-everything-again-from-bronze), so that rows from before the change get the value too.

The new column does not belong in the key of `dim_facility`. If a hospital can have several types in different years, use `max_by` as `facility_name` does.

## Functions worth knowing

| Function or clause | What it does here |
|---|---|
| `measure(x)` | Calculates a measure of a metric view for the groups of the query |
| `xxhash64(a, b)` | Turns values into one number, always the same for the same values |
| `max_by(a, b)` | The value of `a` in the row with the highest `b` |
| `stack(n, ...)` | Turns one row into `n` rows |
| `explode`, `sequence`, `array` | Turn a list into rows, make a list of days, make a list of values |
| `lag(x) OVER (...)` | The value of the row before, here last year |
| `percent_rank() OVER (...)` | The position of a row between 0 and 1 |
| `try_divide(a, b)` | Divides and returns null instead of an error when `b` is zero |
| `count_if(x)` | Counts the rows where `x` is true |
| `IS DISTINCT FROM` | Not equal, and it treats null as a value |
| `GROUP BY ALL` | Groups by every column that is not an aggregation |
| `INSERT ... BY NAME` | Matches columns by name and not by position |
| `* EXCEPT (...)` | All columns without the ones in the brackets |
| `FILTER (WHERE ...)` | Limits one aggregation to some rows |
| `QUALIFY` | Filters on the result of a window function |
| `ANTI JOIN` | The rows of the left table that have no partner |
| `pmod(a, b)` | The remainder of a division, never negative |
| `assert_true(x, text)` | Stops with the text when `x` is false |
| `ai_top_drivers`, `ai_gen` | Find the groups behind a change, and write a text. Both need the [AI Functions](doc_operation.md#ai-and-custom-charts) of Databricks |

## Before you hand over a change

1. Run the notebook you changed, then `run_discharge` from start to end. Running it again is always safe.
2. Look at `gold.report_quality`. All critical checks must be passed.
3. Compare the totals with the first query in the [query guide](doc_query.md#1-how-many-stays-and-what-did-they-cost).
4. If you use the repository, run the [tests](doc_operation.md#tests).
5. Update the document that describes what you changed, because the scripts do not explain themselves.

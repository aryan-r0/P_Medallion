# Incremental load

## The problem

The source is four yearly files behind an API. New York State can add a file for a new year, correct rows in an old file, or publish a whole file again. The pipeline must pick up each of these without reloading everything and without being told.

## What the API offers

Socrata, the platform behind health.data.ny.gov, keeps four system columns for every row. They are hidden unless they are asked for.

| System column | Meaning | Used for |
|---|---|---|
| `:id` | Permanent row identifier | Paging and the merge key |
| `:created_at` | When the row was added | Finding deletions |
| `:updated_at` | When the row last changed | The watermark |
| `:version` | Changes whenever the row changes | Skipping rows that did not change |

Today every row of a file carries the same `:updated_at`, because New York published each file in one go. If a file is republished that way, every row counts as changed and that one dataset is loaded again, while the other three are skipped. If only some rows are corrected, only those rows are loaded.

A SPARCS row has no published identifier, so `:id` is the only reliable key. All 8,561,184 values are unique across the four files.

## How a load is chosen

The cell `land_discharge` of the bronze notebook runs once per dataset and compares the source with the last manifest.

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
---
flowchart TD
  start["Ask the source for its row count<br/>and latest :updated_at"] --> first{"Is there an<br/>earlier load?"}
  first -- no --> full["Full load"]
  first -- yes --> same{"Same count and same<br/>latest update?"}
  same -- yes --> skip["Skip. Nothing is downloaded"]
  same -- no --> deleted{"Are rows from the last load<br/>missing at the source?"}
  deleted -- yes --> full
  deleted -- no --> incremental["Incremental load<br/>only rows with :updated_at after the watermark"]

  classDef open fill:#257de0,stroke:#257de0,color:#ffffff
  class full,skip,incremental open
```

| Load type | When | What is downloaded |
|---|---|---|
| `full` | First load, or the source removed or replaced rows | Every row |
| `incremental` | Rows were added or changed | Only the rows after the watermark |
| `skip` | Nothing changed | Nothing. This costs one small request |

Rows removed at the source are found by counting the rows created on or before the watermark. If that count is lower than the count at the last load, rows are gone, and only a full load can say which ones.

## How a load is made safe

1. Pages of 50,000 rows are read in `:id` order, each starting after the last `:id` of the page before. This is stable while the source changes and does not slow down on later pages, unlike paging by offset.
2. When the last page is saved, the number of landed rows must equal the number the source promised, and the source must not have changed during the download. If either is false the notebook fails.
3. Only then is `manifest.json` written. A folder without a manifest is ignored, so a download that stopped half way can never reach bronze.

```json
{
  "source_dataset_id": "sf4k-39ay",
  "load_id": "20261224T053647689609Z",
  "load_type": "full",
  "landed_row_count": 2196737,
  "source_row_count": 2196737,
  "source_updated_at": "2025-10-10T13:32:58.117Z"
}
```

## How each layer applies a load

| Layer | What it processes | How |
|---|---|---|
| `bronze.raw_discharge` | Manifests that are not in `bronze.log_load` | `MERGE` on dataset and row id. Unchanged versions are skipped. On a full load, rows that are missing from the file get `is_deleted = true` |
| `silver.clean_discharge` | Bronze rows with a `bronze_loaded_at` after the latest one in silver | `MERGE` on `discharge_id` |
| `gold.dim_*` | All active silver rows | `INSERT OVERWRITE` |
| `gold.fact_discharge` | Silver rows with a `silver_loaded_at` after the latest one in the fact | `MERGE` on `discharge_id`. Deleted rows are removed |
| `gold.report_*` tables | The current gold tables | `CREATE OR REPLACE TABLE` |
| `gold.report_ai_driver`, `gold.report_ai_summary` | The current reports | `INSERT OVERWRITE`, so the last text stays when the AI is not available |
| Views, dashboard, Genie | Nothing | They always read the current tables |

After each merge, bronze counts its active rows for that dataset and compares the result with the count at the source. A mismatch fails the run, and the load stays pending until it is fixed.

## What happens in each situation

| Situation | Result |
|---|---|
| The project runs again and nothing changed | Every dataset is skipped and no table row changes |
| 500 rows are corrected in the 2022 file | 500 rows are downloaded, merged and carried to the fact |
| The 2023 file is withdrawn and published again | A full load of that one dataset. Old rows leave gold and stay in bronze with `is_deleted = true` |
| A file gains a new column | Bronze adds the column by itself. Silver ignores it until someone decides how to clean it |
| A file for 2025 is published | Add its id to `DATASET_IDS` in the bronze notebook and run `run_discharge` |
| A run fails half way | Run `run_discharge` again. Finished cells repeat without effect and pending loads continue |

The first four situations are covered by `tests/test_pipeline.py`. The last one was seen during the full load in `doc_quality.md`: the run was stopped after the first dataset had reached bronze, and the next run loaded only the other three.

## Run everything again from bronze

Changing a cleaning rule in silver only affects rows that arrive later, because silver only reads new bronze rows. To apply a new rule to all rows, empty the two incremental tables and run `run_discharge`. Nothing is downloaded again.

```sql
TRUNCATE TABLE sparcs_dev.silver.clean_discharge;
TRUNCATE TABLE sparcs_dev.gold.fact_discharge;
```

# P_Medallion

An end to end Medallion project on Databricks. It loads 8,561,184 New York hospital discharges (SPARCS, 2021 to 2024) from a public API, keeps them up to date, cleans them, models them as a star schema and serves them through 12 reports, a dashboard and a Genie agent.

```mermaid
flowchart LR
  api["SODA2 API<br/>4 datasets"] --> bronze[("bronze<br/>raw_discharge")] --> silver[("silver<br/>clean_discharge")] --> gold[("gold<br/>fact_discharge<br/>10 dimensions")] --> metric["metric_discharge<br/>20 measures"]
  metric --> report["12 reports"]
  gold --> dashboard["dashboard_discharge"]
  metric --> genie["genie_discharge"]
```

## Start

```bash
databricks auth login --host https://<your-workspace>
databricks bundle deploy --select jobs.job_discharge
databricks bundle run job_discharge
databricks bundle deploy
databricks bundle summary
```

The last command prints the links to the job, the dashboard and Genie. On Databricks Free Edition, read [operation](docs/doc_operation.md#free-edition) first.

## Documentation

| Document | What it covers |
|---|---|
| [Architecture](docs/doc_architecture.md) | Layers, catalog, folders, job, naming convention, design decisions |
| [Incremental load](docs/doc_incremental_load.md) | How new, changed and deleted rows are found and applied |
| [Transformation](docs/doc_transformation.md) | Every cleaning rule, filter and added column, with row counts |
| [Data model](docs/doc_data_model.md) | ER diagram, complete data model, grain and modelling rules |
| [Data dictionary](docs/doc_data_dictionary.md) | Every column of every table |
| [Measures](docs/doc_measure.md) | Every measure and index, its formula and how to read it |
| [Reports, dashboard and Genie](docs/doc_report.md) | What each one shows and how to change it |
| [Data quality](docs/doc_quality.md) | The 41 checks and their results |
| [Insights](docs/doc_insight.md) | What the data says |
| [Operation](docs/doc_operation.md) | Deploy, run, change, fix and test |

## Structure

```
databricks.yml    bundle, variables and the dev and prod targets
resources         job, dashboard and Genie
src               setup, landing, bronze, silver, gold, report, quality, dashboard
tests             pipeline test that runs on a laptop
docs              documentation
```

One file builds one object, and the file, the object and the job task share the same name.

## Good to know

`patient_id`, `admission_date` and `discharge_date` are synthetic. The publisher removed patients and dates, so only the discharge year is real. The generated values always agree with the row, but they cannot answer questions about readmissions, months or weekdays. See the [data dictionary](docs/doc_data_dictionary.md#what-the-synthetic-columns-can-and-cannot-be-used-for).

## Source

New York State Department of Health, Hospital Inpatient Discharges (SPARCS De-Identified): [2021](https://health.data.ny.gov/d/tg3i-cinn), [2022](https://health.data.ny.gov/d/5dtw-tffi), [2023](https://health.data.ny.gov/d/46xm-urtu), [2024](https://health.data.ny.gov/d/sf4k-39ay).

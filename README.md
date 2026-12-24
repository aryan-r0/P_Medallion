# P_Medallion

An end to end Medallion project on Databricks. It loads 8,561,184 New York hospital discharges (SPARCS, 2021 to 2024) from a public API, keeps them up to date, cleans them, models them as a star schema and turns them into 17 reports, an executive dashboard with AI summaries, and a chatbot (Genie) that answers questions about all of it.

```mermaid
flowchart LR
  api["SODA2 API<br/>4 datasets"] --> bronze[("bronze<br/>raw_discharge")] --> silver[("silver<br/>clean_discharge")] --> gold[("gold<br/>fact_discharge<br/>11 dimensions")] --> metric["metric_discharge<br/>27 measures"]
  metric --> report["17 reports<br/>2 written by AI"]
  gold --> report
  report --> dashboard["dashboard_discharge"]
  report --> genie
  metric --> genie["genie_discharge<br/>chatbot"]
  dashboard <-- Ask Genie --> genie
```

## What it says

| For | Finding in 2024 |
|---|---|
| CEO | For the same cases, some hospitals cost $5.7 billion more than the average of their region. Nine hospitals hold half of it |
| CFO | Total costs rose $4.6 billion to $58.0 billion. More patients are the largest reason, and the price of a day is the second |
| COO | Stays longer than the regional average fill 2,324 beds every day |
| CMO | Septicemia causes one in three deaths in hospital |
| CTO | All 41 critical data checks passed, with two warnings to read |

The full story is in the [executive briefing](docs/doc_insight.md).

## Start

```bash
databricks auth login --host https://<your-workspace>
databricks bundle deploy --select jobs.job_discharge
databricks bundle run job_discharge
databricks bundle deploy
databricks bundle summary
```

The last command prints the links to the job, the dashboard and Genie. Two parts need a workspace setting: the custom charts and the AI texts. Read [before you start](docs/doc_operation.md#ai-and-custom-charts). On Databricks Free Edition, follow the [eight steps](docs/doc_operation.md#free-edition) instead.

## Documentation

| Document | What it covers |
|---|---|
| [Executive briefing](docs/doc_insight.md) | What the data says and what to do about it. Start here |
| [Reports, dashboard and Genie](docs/doc_report.md) | Who reads what, how each report is calculated, every chart, the AI parts and the chatbot |
| [Architecture](docs/doc_architecture.md) | Layers, catalog, folders, job, naming convention, design decisions |
| [Incremental load](docs/doc_incremental_load.md) | How new, changed and deleted rows are found and applied |
| [Transformation](docs/doc_transformation.md) | Every cleaning rule, filter and added column, with row counts |
| [Data model](docs/doc_data_model.md) | ER diagram, complete data model, grain and modelling rules |
| [Data dictionary](docs/doc_data_dictionary.md) | Every column of every table and report |
| [Measures](docs/doc_measure.md) | Every measure and index, its formula and how to read it |
| [Data quality](docs/doc_quality.md) | The 44 checks and their results |
| [Operation](docs/doc_operation.md) | Deploy, run, change, fix and test |

## Structure

```
databricks.yml                         bundle and the dev and prod targets
resources                              job, dashboard and Genie
src
├── bronze_discharge.ipynb             API to raw table
├── silver_discharge.ipynb             clean table and its checks
├── gold_discharge.ipynb               star schema, measures, checks and reports
├── land_discharge.py                  download on your own computer, for Free Edition
└── dashboard_discharge.lvdash.json    dashboard
tests                                  tests that run on a laptop
docs                                   documentation
```

One notebook per layer, one schema per layer, one job task per notebook. Inside a notebook, each cell builds one object and has its name as the title.

## Good to know

`patient_id`, `admission_date` and `discharge_date` are synthetic. The publisher removed patients and dates, so only the discharge year is real. The generated values always agree with the row, but they cannot answer questions about readmissions, months or weekdays. See the [data dictionary](docs/doc_data_dictionary.md#what-the-synthetic-columns-can-and-cannot-be-used-for).

## Source

New York State Department of Health, Hospital Inpatient Discharges (SPARCS De-Identified): [2021](https://health.data.ny.gov/d/tg3i-cinn), [2022](https://health.data.ny.gov/d/5dtw-tffi), [2023](https://health.data.ny.gov/d/46xm-urtu), [2024](https://health.data.ny.gov/d/sf4k-39ay).

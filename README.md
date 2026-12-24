# P_Medallion

An end to end Medallion project on Databricks. It loads 8,561,184 New York hospital discharges (SPARCS, 2021 to 2024) from a public API, keeps them up to date, cleans them, models them as a star schema and turns them into 17 reports, an executive dashboard with AI summaries, and a chatbot (Genie) that answers questions about all of it.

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
  source["SPARCS API<br/>4 datasets"] --> bronze["<b>Bronze</b><br/>raw_discharge"] --> silver["<b>Silver</b><br/>clean_discharge"] --> gold["<b>Gold</b><br/>star schema<br/>17 reports"] --> dashboard["<b>Dashboard</b><br/>6 pages"]
  gold --> genie["<b>Chatbot</b><br/>Ask Genie"]

  classDef open fill:#257de0,stroke:#257de0,color:#ffffff
  class source,dashboard,genie open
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

Everything runs in the browser, on Databricks Free Edition or any other Databricks workspace.

1. In Databricks, open **Workspace**, right-click your home folder, choose **Import** and select `P_Medallion.zip`.
2. Open the folder `P_Medallion` and the notebook `run_discharge`, then click **Run all**.
3. Open **Dashboards** in the sidebar and choose **Hospital Discharge Dashboard**. Click **Ask Genie** at the top to use the chatbot.

`P_Medallion.zip` holds the six files of the folder `src`. [Operation](docs/doc_operation.md) explains every step and what to do when one fails.

## Documentation

| Document | What it covers |
|---|---|
| [Executive briefing](docs/doc_insight.md) | What the data says and what to do about it. Start here |
| [Reports, dashboard and Genie](docs/doc_report.md) | Who reads what, how each report is calculated, every chart, the AI parts and the chatbot |
| [Architecture](docs/doc_architecture.md) | Layers, catalog, folders, notebooks, naming convention, design decisions |
| [Incremental load](docs/doc_incremental_load.md) | How new, changed and deleted rows are found and applied |
| [Transformation](docs/doc_transformation.md) | Every cleaning rule, filter and added column, with row counts |
| [Data model](docs/doc_data_model.md) | ER diagram, complete data model, grain and modelling rules |
| [Data dictionary](docs/doc_data_dictionary.md) | Every column of every table and report |
| [Measures](docs/doc_measure.md) | Every measure and index, its formula and how to read it |
| [Query guide](docs/doc_query.md) | For data analysts: which table to read, rules for a right answer, queries with their results |
| [Script walkthrough](docs/doc_script.md) | For developers: every cell and function, what must change together, worked examples |
| [Data quality](docs/doc_quality.md) | The 44 checks and their results |
| [Operation](docs/doc_operation.md) | Import, run, schedule, change, fix and test |

## Structure

```
src
├── run_discharge.ipynb         runs everything, the only file to open
├── bronze_discharge.ipynb      API to raw table
├── silver_discharge.ipynb      clean table and its checks
├── gold_discharge.ipynb        star schema, measures, checks and reports
├── dashboard_discharge.json    the dashboard
└── genie_discharge.json        the chatbot
tests                           automatic tests
docs                            documentation
```

One notebook and one schema per layer. Inside a notebook, each cell builds one object and has its name as the title.

## Good to know

`patient_id`, `admission_date` and `discharge_date` are synthetic. The publisher removed patients and dates, so only the discharge year is real. The generated values always agree with the row, but they cannot answer questions about readmissions, months or weekdays. See the [data dictionary](docs/doc_data_dictionary.md#what-the-synthetic-columns-can-and-cannot-be-used-for).

## Source

New York State Department of Health, Hospital Inpatient Discharges (SPARCS De-Identified): [2021](https://health.data.ny.gov/d/tg3i-cinn), [2022](https://health.data.ny.gov/d/5dtw-tffi), [2023](https://health.data.ny.gov/d/46xm-urtu), [2024](https://health.data.ny.gov/d/sf4k-39ay).

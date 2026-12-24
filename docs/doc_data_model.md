# Data model

The gold layer is a star schema with one fact and eleven dimensions. One row in the fact is one inpatient discharge.

## ER diagram

The table with the orange frame is the fact. Every line shows the foreign key that joins it to a dimension. `dim_date` is used twice and `dim_payer` three times, so their lines name more than one key. Together these are the fourteen foreign keys of `fact_discharge`.

```mermaid
---
config:
  theme: base
  look: classic
  themeVariables:
    useGradient: false
    dropShadow: none
    fontSize: 15px
    primaryColor: "#edf4fd"
    primaryTextColor: "#1b1f23"
    primaryBorderColor: "#257de0"
    lineColor: "#257de0"
    edgeLabelBackground: "#ffffff"
    rowOdd: "#ffffff"
    rowEven: "#edf4fd"
    attributeBackgroundColorOdd: "#ffffff"
    attributeBackgroundColorEven: "#edf4fd"
---
erDiagram
  direction LR
  dim_facility ||--o{ fact_discharge : "facility_key"
  dim_patient_profile ||--o{ fact_discharge : "patient_profile_key"
  dim_admission_type ||--o{ fact_discharge : "admission_type_key"
  dim_disposition ||--o{ fact_discharge : "disposition_key"
  dim_date ||--o{ fact_discharge : "admission_date_key, discharge_date_key"
  dim_payer ||--o{ fact_discharge : "payer_1_key, payer_2_key, payer_3_key"
  fact_discharge }o--|| dim_diagnosis : "diagnosis_key"
  fact_discharge }o--|| dim_procedure : "procedure_key"
  fact_discharge }o--|| dim_drg : "drg_key"
  fact_discharge }o--|| dim_severity : "severity_key"
  fact_discharge }o--|| dim_benchmark : "benchmark_key"

  fact_discharge {
    STRING discharge_id PK
    STRING patient_id
    INT discharge_year
    INT admission_date_key FK
    INT discharge_date_key FK
    BIGINT facility_key FK
    BIGINT patient_profile_key FK
    BIGINT admission_type_key FK
    BIGINT disposition_key FK
    BIGINT diagnosis_key FK
    BIGINT procedure_key FK
    BIGINT drg_key FK
    BIGINT severity_key FK
    BIGINT benchmark_key FK
    BIGINT payer_1_key FK
    BIGINT payer_2_key FK
    BIGINT payer_3_key FK
    INT length_of_stay
    BOOLEAN is_length_of_stay_capped
    INT birth_weight
    DECIMAL total_charges
    DECIMAL total_costs
    TIMESTAMP silver_loaded_at
  }

  dim_facility {
    BIGINT facility_key PK
    STRING permanent_facility_id
    STRING facility_name
    STRING operating_certificate_number
    STRING hospital_county
    STRING hospital_service_area
  }

  dim_patient_profile {
    BIGINT patient_profile_key PK
    STRING age_group
    INT age_group_minimum
    INT age_group_maximum
    STRING gender
    STRING race
    STRING ethnicity
    STRING zip_code_3_digits
  }

  dim_admission_type {
    BIGINT admission_type_key PK
    STRING type_of_admission
    STRING emergency_department_indicator
    BOOLEAN is_emergency_department
  }

  dim_disposition {
    BIGINT disposition_key PK
    STRING patient_disposition
    STRING disposition_group
    BOOLEAN is_expired
  }

  dim_date {
    INT date_key PK
    DATE calendar_date
    INT calendar_year
    INT calendar_quarter
    INT calendar_month
    STRING month_name
    INT day_of_week
    STRING day_name
    BOOLEAN is_weekend
  }

  dim_payer {
    BIGINT payer_key PK
    STRING payment_typology
    STRING payer_group
  }

  dim_diagnosis {
    BIGINT diagnosis_key PK
    STRING ccsr_diagnosis_code
    STRING ccsr_diagnosis_description
  }

  dim_procedure {
    BIGINT procedure_key PK
    STRING ccsr_procedure_code
    STRING ccsr_procedure_description
  }

  dim_drg {
    BIGINT drg_key PK
    STRING apr_drg_code
    STRING apr_drg_description
    STRING apr_mdc_code
    STRING apr_mdc_description
    STRING service_line
    STRING apr_medical_surgical
    BOOLEAN is_surgical
  }

  dim_severity {
    BIGINT severity_key PK
    STRING apr_severity_of_illness_code
    STRING apr_severity_of_illness
    STRING apr_risk_of_mortality
    BOOLEAN is_severe
  }

  dim_benchmark {
    BIGINT benchmark_key PK
    INT discharge_year
    STRING hospital_service_area
    STRING apr_drg_code
    STRING apr_mdc_code
    STRING apr_severity_of_illness_code
    STRING apr_risk_of_mortality
    DOUBLE region_expected_length_of_stay
    DOUBLE region_expected_costs
    DOUBLE region_expected_mortality
    DOUBLE state_expected_length_of_stay
    DOUBLE state_expected_costs
    DOUBLE state_expected_mortality
  }

  classDef fact stroke:#f47230,stroke-width:3px
  class fact_discharge fact
```

## Complete data model

Every object from the source to the dashboard. The dark boxes hold one row for each discharge. The table below shows what each object reads.

```mermaid
---
config:
  theme: base
  look: classic
  themeVariables:
    useGradient: false
    dropShadow: none
    fontSize: 16px
    primaryColor: "#ffffff"
    primaryTextColor: "#1b1f23"
    primaryBorderColor: "#257de0"
    lineColor: "#257de0"
    clusterBkg: "#edf4fd"
    clusterBorder: "#8fbcf0"
    titleColor: "#1b4f96"
    edgeLabelBackground: "#ffffff"
  flowchart:
    wrappingWidth: 320
---
flowchart TB
  source(["New York State SPARCS API<br/>4 datasets, 2021 to 2024"])

  subgraph bronze["BRONZE: the data as published"]
    direction LR
    landing["landing"] --> raw_discharge["raw_discharge"] --> log_load["log_load"]
  end

  subgraph silver["SILVER: clean and typed"]
    direction LR
    clean_discharge["clean_discharge"] --> silver_quality["log_quality"]
  end

  subgraph star["GOLD: star schema"]
    direction LR
    dimension["<b>11 dimensions</b><br/>dim_date<br/>dim_facility<br/>dim_patient_profile<br/>dim_admission_type<br/>dim_disposition<br/>dim_diagnosis<br/>dim_procedure<br/>dim_drg<br/>dim_severity<br/>dim_payer<br/>dim_benchmark"] --> view_discharge["view_discharge"]
    fact_discharge["fact_discharge"] --> view_discharge --> metric_discharge["metric_discharge"] --> gold_quality["log_quality"]
  end

  subgraph report["GOLD: 17 reports"]
    direction LR
    report_executive["<b>Executive</b><br/>report_scorecard<br/>report_action"]
    report_financial["<b>Financial</b><br/>report_cost_driver<br/>report_high_cost<br/>report_payer"]
    report_hospital["<b>Hospital</b><br/>report_facility<br/>report_region"]
    report_service["<b>Service</b><br/>report_service_line<br/>report_diagnosis"]
    report_patient["<b>Patient</b><br/>report_patient_group<br/>report_care_path<br/>report_patient_mix"]
    report_data["<b>Data quality</b><br/>report_quality<br/>report_load<br/>report_guide"]
    report_ai["<b>AI</b><br/>report_ai_summary<br/>report_ai_driver"]
    report_executive ~~~ report_financial ~~~ report_hospital
    report_service ~~~ report_patient ~~~ report_data ~~~ report_ai
  end

  subgraph use["WHAT PEOPLE OPEN"]
    direction LR
    dashboard(["Hospital Discharge Dashboard"]) <-- "Ask Genie" --> genie(["Hospital Discharge Assistant"])
  end

  source --> bronze --> silver --> star --> report --> use

  classDef main fill:#1b4f96,stroke:#1b4f96,color:#ffffff
  classDef open fill:#257de0,stroke:#257de0,color:#ffffff
  class raw_discharge,clean_discharge,fact_discharge main
  class source,dashboard,genie open
```

### What each object reads

| Object | Reads |
|---|---|
| `raw_discharge` | The files in `landing` |
| `clean_discharge` | `raw_discharge` |
| The 11 dimensions and `fact_discharge` | `clean_discharge` |
| `view_discharge` | `fact_discharge` and the 11 dimensions |
| `metric_discharge` | `view_discharge` |
| `report_scorecard`, `report_region`, `report_diagnosis` | `metric_discharge` |
| `report_cost_driver`, `report_high_cost`, `report_payer`, `report_service_line`, `report_patient_group`, `report_care_path`, `report_patient_mix` | `view_discharge` |
| `report_facility` | `report_service_line` |
| `report_quality` | `log_quality` in silver and gold |
| `report_load` | `log_load` and `clean_discharge` |
| `report_action` | `report_scorecard`, `report_cost_driver`, `report_high_cost`, `report_service_line`, `report_facility`, `report_diagnosis`, `report_quality` |
| `report_ai_driver` | `view_discharge`, `report_scorecard` |
| `report_ai_summary` | `report_scorecard`, `report_cost_driver`, `report_payer`, `report_facility`, `report_service_line`, `report_patient_group`, `report_quality` |
| `report_guide` | Nothing. It holds fixed texts |
| Hospital Discharge Dashboard | The 17 reports |
| Hospital Discharge Assistant | The 17 reports and `metric_discharge` |

## Grain and size

| Object | One row is | Rows |
|---|---|---|
| `raw_discharge` | One published row | 8,561,184 |
| `clean_discharge` | One discharge | 8,561,184 |
| `fact_discharge` | One discharge | 8,561,184 |
| `dim_date` | One day | 1,827 |
| `dim_facility` | One hospital, certificate and county | 229 |
| `dim_patient_profile` | One combination of age group, gender, race, ethnicity and ZIP code prefix | 6,208 |
| `dim_admission_type` | One admission type and emergency indicator | 12 |
| `dim_disposition` | One disposition | 19 |
| `dim_diagnosis` | One CCSR diagnosis | 488 |
| `dim_procedure` | One CCSR procedure | 324 |
| `dim_drg` | One DRG and major diagnostic category | 516 |
| `dim_severity` | One severity and risk of mortality | 17 |
| `dim_payer` | One payer | 11 |
| `dim_benchmark` | One year, region, DRG, severity and risk of mortality | 113,169 |

The rows of each report are in [reports](doc_report.md#the-17-reports).

## Modelling rules

| Rule | Detail |
|---|---|
| Surrogate keys | `xxhash64` of the business key. `dim_date` uses the date as `yyyyMMdd` |
| Every join is complete | Each foreign key finds exactly one dimension row. `check_gold` proves it on every run |
| History | Dimensions show the latest description (type 1). The publisher sends corrections, not changes that happened in the real world, so old labels have no use |
| Primary and foreign keys | Declared on the tables. Databricks shows them in Catalog Explorer, and `RELY` on the primary keys lets the optimizer skip joins it does not need. Databricks does not enforce them, so `check_gold` does |
| Clustering | The fact and silver are clustered by `discharge_year`, the filter almost every question uses. Bronze is clustered by `source_dataset_id` |
| Measures in the fact | `length_of_stay`, `birth_weight`, `total_charges` and `total_costs`. The first, third and fourth can be summed. Birth weight should only be averaged |

## Why these dimensions

| Dimension | Question it answers |
|---|---|
| `dim_facility` | Where was the patient treated? |
| `dim_patient_profile` | What kind of patient was it? |
| `dim_admission_type` | How did the patient come in? |
| `dim_disposition` | How did the stay end? |
| `dim_diagnosis` | What was wrong? |
| `dim_procedure` | What was done? |
| `dim_drg` | What was the hospital paid for? |
| `dim_severity` | How sick was the patient? |
| `dim_payer` | Who paid? |
| `dim_benchmark` | What would the same case normally cost, and how long would it stay? |
| `dim_date` | When? Only the year is real |

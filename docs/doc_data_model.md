# Data model

The gold layer is a star schema with one fact and eleven dimensions. One row in the fact is one inpatient discharge.

## ER diagram

`dim_date` is used twice and `dim_payer` three times, so the diagram shows one line for each use. These are the fourteen foreign keys of `fact_discharge`.

```mermaid
erDiagram
  dim_date ||--o{ fact_discharge : "admission_date_key"
  dim_date ||--o{ fact_discharge : "discharge_date_key"
  dim_facility ||--o{ fact_discharge : "facility_key"
  dim_patient_profile ||--o{ fact_discharge : "patient_profile_key"
  dim_admission_type ||--o{ fact_discharge : "admission_type_key"
  dim_disposition ||--o{ fact_discharge : "disposition_key"
  dim_diagnosis ||--o{ fact_discharge : "diagnosis_key"
  dim_procedure ||--o{ fact_discharge : "procedure_key"
  dim_drg ||--o{ fact_discharge : "drg_key"
  dim_severity ||--o{ fact_discharge : "severity_key"
  dim_payer ||--o{ fact_discharge : "payer_1_key"
  dim_payer ||--o{ fact_discharge : "payer_2_key"
  dim_payer ||--o{ fact_discharge : "payer_3_key"
  dim_benchmark ||--o{ fact_discharge : "benchmark_key"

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
  dim_payer {
    BIGINT payer_key PK
    STRING payment_typology
    STRING payer_group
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
```

## Complete data model

Every object from the source to the dashboard, and what each one reads.

```mermaid
flowchart LR
  source["SODA2 API<br/>4 datasets"]

  subgraph bronze
    landing[("landing")]
    raw_discharge[("raw_discharge")]
    log_load[("log_load")]
  end

  subgraph silver
    clean_discharge[("clean_discharge")]
    silver_quality[("log_quality")]
  end

  subgraph gold
    direction LR
    dim_date[("dim_date")]
    dim_facility[("dim_facility")]
    dim_patient_profile[("dim_patient_profile")]
    dim_admission_type[("dim_admission_type")]
    dim_disposition[("dim_disposition")]
    dim_diagnosis[("dim_diagnosis")]
    dim_procedure[("dim_procedure")]
    dim_drg[("dim_drg")]
    dim_severity[("dim_severity")]
    dim_payer[("dim_payer")]
    dim_benchmark[("dim_benchmark")]
    fact_discharge[("fact_discharge")]
    view_discharge["view_discharge"]
    metric_discharge["metric_discharge"]
    gold_quality[("log_quality")]
    report_state[("report_scorecard<br/>report_region<br/>report_diagnosis")]
    report_cost_driver[("report_cost_driver")]
    report_detail[("report_high_cost<br/>report_payer<br/>report_patient_group<br/>report_care_path<br/>report_patient_mix")]
    report_service_line[("report_service_line")]
    report_facility[("report_facility")]
    report_action[("report_action")]
    report_log["report_load<br/>report_quality"]
    report_guide[("report_guide")]
    report_ai[("report_ai_driver<br/>report_ai_summary")]
  end

  dashboard_discharge{{"dashboard_discharge"}}
  genie_discharge{{"genie_discharge"}}

  source --> landing --> raw_discharge --> clean_discharge
  raw_discharge --> log_load
  clean_discharge --> dim_date & dim_facility & dim_patient_profile & dim_admission_type & dim_disposition & dim_diagnosis & dim_procedure & dim_drg & dim_severity & dim_payer & dim_benchmark & fact_discharge
  dim_date & dim_facility & dim_patient_profile & dim_admission_type & dim_disposition & dim_diagnosis & dim_procedure & dim_drg & dim_severity & dim_payer & dim_benchmark & fact_discharge --> view_discharge
  view_discharge --> metric_discharge --> report_state
  view_discharge --> report_cost_driver & report_detail & report_service_line
  report_service_line --> report_facility
  report_state & report_cost_driver & report_detail & report_service_line & report_facility & report_log --> report_action
  view_discharge & report_action --> report_ai
  clean_discharge --> silver_quality
  metric_discharge --> gold_quality
  log_load & silver_quality & gold_quality & clean_discharge --> report_log
  report_state & report_cost_driver & report_detail & report_service_line & report_facility & report_action & report_log & report_guide & report_ai --> dashboard_discharge
  metric_discharge & report_state & report_cost_driver & report_detail & report_service_line & report_facility & report_action & report_log & report_guide & report_ai --> genie_discharge
  dashboard_discharge <-- Ask Genie --> genie_discharge
```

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

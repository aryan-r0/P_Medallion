# Data dictionary

## Source files

| Dataset id | Discharge year | Rows | Published at |
|---|---|---|---|
| `tg3i-cinn` | 2021 | 2,135,260 | https://health.data.ny.gov/resource/tg3i-cinn.json |
| `5dtw-tffi` | 2022 | 2,103,433 | https://health.data.ny.gov/resource/5dtw-tffi.json |
| `46xm-urtu` | 2023 | 2,125,754 | https://health.data.ny.gov/resource/46xm-urtu.json |
| `sf4k-39ay` | 2024 | 2,196,737 | https://health.data.ny.gov/resource/sf4k-39ay.json |
| Total | | 8,561,184 | |

One row is one inpatient discharge. The files are de-identified by the publisher: there is no patient, no date and no exact age.

## Every published column and where it goes

All 35 published columns are kept. Nothing is dropped in bronze or silver. In gold, each column lands in the dimension or fact that owns it.

| # | Published column | In files | Meaning | Silver type | Gold object |
|---|---|---|---|---|---|
| 1 | `hospital_service_area` | 2021 to 2023 | Region of the hospital, one of eight | STRING | `dim_facility` |
| 2 | `health_service_area` | 2024 | The same column under its new name | STRING | Merged into `hospital_service_area` |
| 3 | `hospital_county` | All | County of the hospital | STRING | `dim_facility` |
| 4 | `operating_certificate_number` | All | Licence number of the operator | STRING | `dim_facility` |
| 5 | `permanent_facility_id` | All | Permanent hospital identifier | STRING | `dim_facility` |
| 6 | `facility_name` | All | Hospital name | STRING | `dim_facility` |
| 7 | `age_group` | All | Age at admission in five bands | STRING | `dim_patient_profile` |
| 8 | `zip_code_3_digits` | 2021 to 2023 | First three digits of the patient's ZIP code, `OOS` for out of state | STRING | `dim_patient_profile` |
| 9 | `zip_code` | 2024 | The same column under its new name | STRING | Merged into `zip_code_3_digits` |
| 10 | `gender` | All | `F`, `M` or `U` for unknown | STRING | `dim_patient_profile` |
| 11 | `race` | All | Four published categories | STRING | `dim_patient_profile` |
| 12 | `ethnicity` | All | Four published categories | STRING | `dim_patient_profile` |
| 13 | `length_of_stay` | All | Days in hospital, the first and last day included, capped at 120 | INT | `fact_discharge` |
| 14 | `type_of_admission` | All | Emergency, Elective, Newborn, Urgent, Trauma or Not Available | STRING | `dim_admission_type` |
| 15 | `patient_disposition` | All | Where the patient went, or `Expired` | STRING | `dim_disposition` |
| 16 | `discharge_year` | All | Year of discharge | INT | `fact_discharge` |
| 17 | `ccsr_diagnosis_code` | All | AHRQ clinical category of the main diagnosis | STRING | `dim_diagnosis` |
| 18 | `ccsr_diagnosis_description` | All | Its label | STRING | `dim_diagnosis` |
| 19 | `ccsr_procedure_code` | All | AHRQ clinical category of the main procedure | STRING | `dim_procedure` |
| 20 | `ccsr_procedure_description` | All | Its label | STRING | `dim_procedure` |
| 21 | `apr_drg_code` | All | Diagnosis related group, the unit hospitals are paid by | STRING | `dim_drg` |
| 22 | `apr_drg_description` | All | Its label | STRING | `dim_drg` |
| 23 | `apr_mdc_code` | All | Major diagnostic category, roughly a body system | STRING | `dim_drg` |
| 24 | `apr_mdc_description` | All | Its label | STRING | `dim_drg` |
| 25 | `apr_severity_of_illness_code` | All | 0 to 4 | STRING | `dim_severity` |
| 26 | `apr_severity_of_illness` | All | Undetermined, Minor, Moderate, Major or Extreme | STRING | `dim_severity` |
| 27 | `apr_risk_of_mortality` | All | The same scale for the risk of dying | STRING | `dim_severity` |
| 28 | `apr_medical_surgical` | All | Medical, Surgical or Not Applicable | STRING | `dim_drg` |
| 29 | `payment_typology_1` | All | Primary payer | STRING | `dim_payer` |
| 30 | `payment_typology_2` | All | Secondary payer | STRING | `dim_payer` |
| 31 | `payment_typology_3` | All | Tertiary payer | STRING | `dim_payer` |
| 32 | `birth_weight` | All | Grams, rounded to 100, newborns only | INT | `fact_discharge` |
| 33 | `emergency_department_indicator` | All | `Y` when the stay has an emergency department charge | STRING | `dim_admission_type` |
| 34 | `total_charges` | All | What the hospital billed | DECIMAL(18, 2) | `fact_discharge` |
| 35 | `total_costs` | All | Estimated cost of the care | DECIMAL(18, 2) | `fact_discharge` |

`health_service_area` and `zip_code` also stay in silver exactly as published in 2024. They are null for earlier years.

## Columns added in bronze

| Column | Rule |
|---|---|
| `source_dataset_id` | Id of the dataset the row came from |
| `source_row_id` | Socrata `:id` |
| `source_row_version` | Socrata `:version` |
| `source_created_at` | Socrata `:created_at` |
| `source_updated_at` | Socrata `:updated_at` |
| `load_id` | The load that last wrote the row |
| `is_deleted` | True when the row no longer exists at the source |
| `bronze_loaded_at` | When the row was last written |

## Columns added in silver

| Column | Rule | Real or synthetic |
|---|---|---|
| `discharge_id` | `DIS-`, the year, `-` and the first 16 hexadecimal characters of the SHA-256 of `source_dataset_id` and `source_row_id` | Real key of a real row. The value itself is generated |
| `patient_id` | `PAT-` and the last 16 characters of the same hash | Synthetic |
| `discharge_date` | A day inside the published `discharge_year`, chosen by a hash of the row | Synthetic day, real year |
| `admission_date` | `discharge_date` minus `length_of_stay` plus one day | Synthetic day |
| `is_length_of_stay_capped` | True when the source shows `120+` or `120 +` | Real |
| `is_deleted`, `bronze_loaded_at` | Carried from bronze | Real |
| `silver_loaded_at` | When silver last wrote the row | Real |

### What the synthetic columns can and cannot be used for

You asked for `admission_date`, `discharge_date`, `discharge_id`, `patient_id` and optionally `age`, as long as they fit the row and the dataset. They are built so that they always agree with the rest of the row:

- `discharge_date` is always inside the published year.
- `discharge_date - admission_date + 1` always equals `length_of_stay`. This is the publisher's own definition of length of stay.
- The same source row always gets the same values, even after a full reload.
- `patient_id` is unique per discharge, because the files do not say which discharges belong to the same person.

The publisher removed the real dates and identities on purpose. So these columns cannot answer questions about months, weekdays, seasons, repeat patients or readmissions, and the Genie agent is told to refuse them. A stay that is capped at 120 days gets an admission date that is 120 days back, although the real one is earlier.

`age` was not added. The files only publish five age bands, and one random age inside a band would look exact without being true. `dim_patient_profile` has `age_group_minimum` and `age_group_maximum` instead, which are facts and still allow numeric filters.

## Gold columns

### dim_date

One row per calendar day, from the first year of any admission to the end of the last discharge year.

| Column | Type | Rule |
|---|---|---|
| `date_key` | INT | `calendar_date` as `yyyyMMdd`. Primary key |
| `calendar_date` | DATE | The day |
| `calendar_year`, `calendar_quarter`, `calendar_month` | INT | Parts of the date |
| `month_name`, `day_name` | STRING | English names |
| `day_of_week` | INT | 1 for Monday to 7 for Sunday |
| `is_weekend` | BOOLEAN | Saturday or Sunday |

### dim_facility

One row per hospital, operating certificate and county.

| Column | Type | Rule |
|---|---|---|
| `facility_key` | BIGINT | Hash of the three columns above. Primary key |
| `permanent_facility_id` | STRING | From silver |
| `facility_name` | STRING | The name in the latest year, for all years |
| `operating_certificate_number` | STRING | From silver |
| `hospital_county` | STRING | From silver |
| `hospital_service_area` | STRING | From silver |

### dim_patient_profile

One row per combination of age group, gender, race, ethnicity and ZIP code prefix. It describes a kind of patient, not a person.

| Column | Type | Rule |
|---|---|---|
| `patient_profile_key` | BIGINT | Hash of the five columns. Primary key |
| `age_group` | STRING | From silver |
| `age_group_minimum` | INT | Lowest age in the band |
| `age_group_maximum` | INT | Highest age in the band, null for `70 or Older` |
| `gender`, `race`, `ethnicity`, `zip_code_3_digits` | STRING | From silver |

### dim_admission_type

One row per type of admission and emergency department indicator.

| Column | Type | Rule |
|---|---|---|
| `admission_type_key` | BIGINT | Hash of both columns. Primary key |
| `type_of_admission` | STRING | From silver |
| `emergency_department_indicator` | STRING | From silver |
| `is_emergency_department` | BOOLEAN | Indicator is `Y` |

### dim_disposition

One row per patient disposition.

| Column | Type | Rule |
|---|---|---|
| `disposition_key` | BIGINT | Hash of `patient_disposition`. Primary key |
| `patient_disposition` | STRING | From silver |
| `disposition_group` | STRING | See the table below |
| `is_expired` | BOOLEAN | The patient died in hospital |

| `disposition_group` | Published dispositions |
|---|---|
| Home | Home or Self Care |
| Home Health | Home w/ Home Health Services |
| Post-Acute Facility | Skilled Nursing Home, Inpatient Rehabilitation Facility, Medicare Cert Long Term Care Hospital, Medicaid Cert Nursing Facility, Facility w/ Custodial/Supportive Care, Hosp Basd Medicare Approved Swing Bed |
| Hospital Transfer | Short-term Hospital, Psychiatric Hospital or Unit of Hosp, Cancer Center or Childrens Hospital, Critical Access Hospital, Federal Health Care Facility |
| Hospice | Hospice - Home, Hospice - Medical Facility |
| Left Against Medical Advice | Left Against Medical Advice |
| Expired | Expired |
| Other | Another Type Not Listed, Court/Law Enforcement, and any value published later |

### dim_diagnosis and dim_procedure

One row per CCSR code.

| Column | Type | Rule |
|---|---|---|
| `diagnosis_key`, `procedure_key` | BIGINT | Hash of the code. Primary key |
| `ccsr_diagnosis_code`, `ccsr_procedure_code` | STRING | From silver |
| `ccsr_diagnosis_description`, `ccsr_procedure_description` | STRING | The label in the latest year |

### dim_drg

One row per DRG and major diagnostic category, because 13 DRGs belong to more than one category.

| Column | Type | Rule |
|---|---|---|
| `drg_key` | BIGINT | Hash of both codes. Primary key |
| `apr_drg_code`, `apr_mdc_code` | STRING | From silver |
| `apr_drg_description`, `apr_mdc_description` | STRING | The label in the latest year |
| `apr_medical_surgical` | STRING | The value in the latest year |
| `is_surgical` | BOOLEAN | Value is `Surgical` |

### dim_severity

One row per severity of illness and risk of mortality.

| Column | Type | Rule |
|---|---|---|
| `severity_key` | BIGINT | Hash of the severity code and the risk of mortality. Primary key |
| `apr_severity_of_illness_code`, `apr_severity_of_illness`, `apr_risk_of_mortality` | STRING | From silver |
| `is_severe` | BOOLEAN | Severity is Major or Extreme |

### dim_payer

One row per payer. The fact joins to it three times, for the primary, secondary and tertiary payer.

| Column | Type | Rule |
|---|---|---|
| `payer_key` | BIGINT | Hash of `payment_typology`. Primary key |
| `payment_typology` | STRING | From silver |
| `payer_group` | STRING | See the table below |

| `payer_group` | Published payers |
|---|---|
| Medicare | Medicare |
| Medicaid | Medicaid |
| Commercial | Private Health Insurance, Blue Cross/Blue Shield, Managed Care, Unspecified |
| Other Government | Federal/State/Local/VA, Department of Corrections |
| Self-Pay | Self-Pay |
| Not Available | Not Available |
| Not Applicable | Not Applicable |
| Other | Miscellaneous/Other, and any value published later |

### fact_discharge

One row per discharge.

| Column | Type | Rule |
|---|---|---|
| `discharge_id` | STRING | Primary key |
| `patient_id` | STRING | Synthetic, see above |
| `discharge_year` | INT | The published year, used to cluster the table |
| `admission_date_key`, `discharge_date_key` | INT | Join to `dim_date` |
| `facility_key`, `patient_profile_key`, `admission_type_key`, `disposition_key`, `diagnosis_key`, `procedure_key`, `drg_key`, `severity_key` | BIGINT | Join to the dimension with the same name |
| `payer_1_key`, `payer_2_key`, `payer_3_key` | BIGINT | Join to `dim_payer` |
| `length_of_stay` | INT | Days |
| `is_length_of_stay_capped` | BOOLEAN | The real stay was 120 days or longer |
| `birth_weight` | INT | Grams, null when it is not a newborn |
| `total_charges`, `total_costs` | DECIMAL(18, 2) | US dollars |
| `silver_loaded_at` | TIMESTAMP | Watermark of the incremental load |

### view_discharge

The fact joined to all ten dimensions, one row per discharge. The metric view and the dashboard read it. It adds no rule of its own.

## Audit columns

### log_load

| Column | Type | Rule |
|---|---|---|
| `source_dataset_id`, `load_id`, `load_type` | STRING | From the manifest |
| `landed_row_count` | BIGINT | Rows downloaded in this load |
| `source_row_count` | BIGINT | Rows at the source at that moment |
| `source_updated_at` | TIMESTAMP | Watermark for the next load |
| `loaded_at` | TIMESTAMP | When bronze finished the load |

### log_quality

| Column | Type | Rule |
|---|---|---|
| `table_name`, `check_level`, `check_name` | STRING | Which check, and whether it is `critical` or `warning` |
| `failed_row_count` | BIGINT | Rows that break the rule |
| `is_passed` | BOOLEAN | True when no row breaks it |
| `checked_at` | TIMESTAMP | When the check ran |

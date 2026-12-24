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

The project was asked to add `admission_date`, `discharge_date`, `discharge_id`, `patient_id` and optionally `age`, as long as they fit the row and the dataset. They are built so that they always agree with the rest of the row:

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
| `service_line` | STRING | A plain name for the major diagnostic category, see the table below |
| `apr_medical_surgical` | STRING | The value in the latest year |
| `is_surgical` | BOOLEAN | Value is `Surgical` |

| `service_line` | `apr_mdc_code` |
|---|---|
| Transplants | 00 |
| Brain and nerves | 01 |
| Eyes | 02 |
| Ear, nose and throat | 03 |
| Lungs and breathing | 04 |
| Heart and circulation | 05 |
| Digestive system | 06 |
| Liver and pancreas | 07 |
| Bones and joints | 08 |
| Skin and breast | 09 |
| Diabetes and metabolism | 10 |
| Kidneys and urinary tract | 11 |
| Male reproductive system | 12 |
| Female reproductive system | 13 |
| Pregnancy and childbirth | 14 |
| Newborns | 15 |
| Blood and immune system | 16 |
| Blood cancers and chemotherapy | 17 |
| Severe infections | 18 |
| Mental health | 19 |
| Alcohol and drug use | 20 |
| Injuries and poisoning | 21 |
| Burns | 22 |
| Rehabilitation and aftercare | 23 |
| HIV | 24 |
| Major trauma | 25 |
| Other | Any code published later |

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

### dim_benchmark

One row per discharge year, region, DRG, major diagnostic category, severity of illness and risk of mortality. It holds what a stay of this kind normally needs. How it is used is in [measures](doc_measure.md#expected-values).

| Column | Type | Rule |
|---|---|---|
| `benchmark_key` | BIGINT | Hash of the six columns below. Primary key |
| `discharge_year` | INT | From silver |
| `hospital_service_area`, `apr_drg_code`, `apr_mdc_code`, `apr_severity_of_illness_code`, `apr_risk_of_mortality` | STRING | From silver |
| `region_expected_length_of_stay` | DOUBLE | Average days of these stays in the region |
| `region_expected_costs` | DOUBLE | Average costs of these stays in the region |
| `region_expected_mortality` | DOUBLE | Share of these stays that ended in death in the region |
| `state_expected_length_of_stay`, `state_expected_costs`, `state_expected_mortality` | DOUBLE | The same for the whole state |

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
| `benchmark_key` | BIGINT | Joins to `dim_benchmark` |
| `length_of_stay` | INT | Days |
| `is_length_of_stay_capped` | BOOLEAN | The real stay was 120 days or longer |
| `birth_weight` | INT | Grams, null when it is not a newborn |
| `total_charges`, `total_costs` | DECIMAL(18, 2) | US dollars |
| `silver_loaded_at` | TIMESTAMP | Watermark of the incremental load |

### view_discharge

The fact joined to all eleven dimensions, one row per discharge. The metric view and the reports read it. It adds no rule of its own.

## Report columns

These columns mean the same in every report that has them:

| Column | Type | Rule |
|---|---|---|
| `discharge_year` | INT | The published year |
| `hospital_service_area`, `hospital_county`, `permanent_facility_id`, `facility_name` | STRING | The hospital, from `dim_facility` |
| `discharge_count` | BIGINT | Number of stays |
| `patient_day_count` | BIGINT | Sum of `length_of_stay` |
| `total_charges`, `total_costs` | DECIMAL | Sums in US dollars |
| `average_costs`, `average_costs_per_day`, `average_length_of_stay`, `mortality_rate`, `charge_to_cost_ratio` | DECIMAL or DOUBLE | As in [measures](doc_measure.md) |
| `death_count` | BIGINT | Stays that ended in death |
| `expected_patient_day_count`, `expected_costs`, `expected_death_count` | DOUBLE | Sums of the expected values of the region |
| `costs_index`, `length_of_stay_index`, `mortality_index` | DOUBLE | Real / expected. Against the region in `report_facility`, against the state in `report_region` |

### report_scorecard

| Column | Type | Rule |
|---|---|---|
| `measure_order` | INT | Position on the dashboard |
| `perspective` | STRING | Growth, Finance, Operations or Quality |
| `measure_name` | STRING | Name in plain words |
| `measure_unit` | STRING | How to show the value: `count`, `billion`, `dollar`, `days` or `percent` |
| `better_direction` | STRING | `lower`, `higher` or `neutral` |
| `measure_value`, `previous_value` | DOUBLE | This year and the year before |
| `change_rate` | DOUBLE | This year / last year - 1 |
| `measure_status` | STRING | First year, Stable, Better, Worse, Higher or Lower |

### report_action

| Column | Type | Rule |
|---|---|---|
| `action_order` | INT | Position on the dashboard |
| `action_owner` | STRING | CEO, CFO, COO, CMO or CTO |
| `finding` | STRING | What the data shows |
| `next_step` | STRING | What to do first |
| `action_size` | STRING | What is at stake, with its unit |

### report_cost_driver

| Column | Type | Rule |
|---|---|---|
| `cost_driver` | STRING | Number of stays, Type of cases, Length of stay or Cost per day |
| `costs_change` | DOUBLE | Dollars added or removed since the year before. The first year has no rows |

### report_high_cost

| Column | Type | Rule |
|---|---|---|
| `costs_group` | STRING | Top 1%, Next 4%, Next 15% or Other 80% of all stays of the state in the year, by costs |

### report_payer

| Column | Type | Rule |
|---|---|---|
| `payer_group` | STRING | Group of the primary payer |

### report_service_line

| Column | Type | Rule |
|---|---|---|
| `service_line` | STRING | From `dim_drg` |
| `left_against_medical_advice_count` | BIGINT | Stays that ended against medical advice |
| `is_costs_reliable` | BOOLEAN | The charges of the hospital in the year are at least as high as its costs |
| `costs_gap` | DOUBLE | Costs above expected costs, never below zero. Zero when `is_costs_reliable` is false |
| `bed_gap_count` | DOUBLE | Days above expected days, never below zero, divided by 365 |
| `state_expected_costs` | DOUBLE | Expected costs of the same cases at the state average. The heatmap and the county map use it to compare regions |

### report_facility

| Column | Type | Rule |
|---|---|---|
| `is_costs_reliable` | BOOLEAN | As above |
| `costs_gap`, `bed_gap_count` | DOUBLE | Sums over the services of the hospital |
| `costs_gap_rank` | INT | 1 is the largest gap of the year |
| `largest_gap_service_line` | STRING | The service with the largest `costs_gap` |
| `average_costs_growth_rate` | DECIMAL | Change of `average_costs` since the year before |
| `is_mortality_high` | BOOLEAN | At least 1,000 discharges, mortality index of 1.25 or more, and deaths above expected by more than three times the square root of expected |
| `mortality_high_year_count` | BIGINT | Years in which `is_mortality_high` is true |
| `focus_area` | STRING | The first thing to work on, see [reports](doc_report.md#how-each-report-is-calculated) |

### report_region

| Column | Type | Rule |
|---|---|---|
| `facility_count` | BIGINT | Hospitals in the region |
| `costs_share_rate` | DECIMAL | Share of all costs of the year |
| `discharge_count_growth_rate`, `average_costs_growth_rate` | DOUBLE or DECIMAL | Change since the year before |

### report_diagnosis

| Column | Type | Rule |
|---|---|---|
| `ccsr_diagnosis_code`, `ccsr_diagnosis_description` | STRING | From `dim_diagnosis` |
| `discharge_share_rate`, `costs_share_rate`, `death_share_rate` | DOUBLE or DECIMAL | Share of all stays, costs and deaths of the year |
| `discharge_count_change`, `discharge_count_growth_rate` | BIGINT, DOUBLE | Change since the year before, as a number and as a rate |

### report_patient_group

| Column | Type | Rule |
|---|---|---|
| `group_type` | STRING | Age, Gender, Race or Payer. Every stay is counted once in each, so choose one type before adding up |
| `group_name` | STRING | The group, for example `Medicaid` |
| `emergency_department_count` | BIGINT | Stays that came through the emergency department |
| `left_against_medical_advice_count` | BIGINT | Stays that ended against medical advice |
| `weighed_newborn_count` | BIGINT | Stays with a known birth weight |
| `low_birth_weight_count` | BIGINT | Of those, under 2,500 grams |

### report_care_path

| Column | Type | Rule |
|---|---|---|
| `payer_group` | STRING | Medicare, Medicaid, Commercial or Other payer |
| `care_type` | STRING | Births, Mental health and addiction, Surgery or Medical care, see [reports](doc_report.md#how-each-report-is-calculated) |
| `care_outcome` | STRING | Where the patient goes next, from `disposition_group`: Home, Home with nursing, Nursing home or rehab, Another hospital, Hospice or died, Left early or other |

### report_patient_mix

| Column | Type | Rule |
|---|---|---|
| `age_group`, `gender` | STRING | From `dim_patient_profile` |
| `severity_of_illness` | STRING | From `dim_severity`: Minor, Moderate, Major or Extreme |
| `is_emergency_department` | BOOLEAN | The stay started in the emergency department |
| `is_severe` | BOOLEAN | Severity Major or Extreme |

### report_guide

| Column | Type | Rule |
|---|---|---|
| `guide_type` | STRING | Page, Term, Chart, Data or Report |
| `guide_name` | STRING | Title of the page or chart, the word, or the name of the report |
| `meaning` | STRING | What it is, in plain words |
| `how_to_use` | STRING | How to read it, where to find it, or a question it answers |

### report_ai_driver

| Column | Type | Rule |
|---|---|---|
| `discharge_year` | INT | The latest year. It is compared with the year before |
| `driver_level` | INT | 1 for one group, for example a payer. 2 or more for a combination, for example a payer in a region |
| `driver_name` | STRING | The group in plain words, for example `Payer: Medicare` |
| `previous_total_costs`, `total_costs` | DOUBLE | Costs of the group last year and this year |
| `costs_change` | DOUBLE | The difference. Groups overlap, so do not add them up |
| `costs_growth_rate` | DOUBLE | The change compared with last year, as given by `ai_top_drivers` |

### report_ai_summary

| Column | Type | Rule |
|---|---|---|
| `page_name` | STRING | Page of the dashboard |
| `summary` | STRING | Three sentences, written by AI and separated by `\|` |
| `created_at` | TIMESTAMP | When the text was written |

### report_quality and report_load

`report_quality` has the columns of [log_quality](#log_quality) for the latest run. `report_load` has the columns of [log_load](#log_load) and the `discharge_year` of the file.

## Log columns

### log_load

`bronze.log_load`, one row per load.

| Column | Type | Rule |
|---|---|---|
| `source_dataset_id`, `load_id`, `load_type` | STRING | From the manifest |
| `landed_row_count` | BIGINT | Rows downloaded in this load |
| `source_row_count` | BIGINT | Rows at the source at that moment |
| `source_updated_at` | TIMESTAMP | Watermark for the next load |
| `loaded_at` | TIMESTAMP | When bronze finished the load |

### log_quality

`silver.log_quality` and `gold.log_quality` have the same columns, one row per check and run.

| Column | Type | Rule |
|---|---|---|
| `table_name`, `check_level`, `check_name` | STRING | Which check, and whether it is `critical` or `warning` |
| `failed_row_count` | BIGINT | Rows that break the rule |
| `is_passed` | BOOLEAN | True when no row breaks it |
| `checked_at` | TIMESTAMP | When the check ran |

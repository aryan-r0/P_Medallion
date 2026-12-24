# Transformation

Every cleaning rule, filter and derived column, in the order they run. Row counts are measured on the four files as published on 24 December 2026.

## Principles

1. Bronze is a copy. All values stay text, exactly as published.
2. A clean value never hides the published one. Bronze keeps it, and each rule below says what changes.
3. When a label changed between years, the newest published spelling wins, so a chart over four years shows one bar and not two.
4. A blank in a descriptive column becomes a label that says why it is blank. A blank in a number stays blank, so an average is never pulled towards zero.
5. No row is removed because it looks odd. Odd rows are counted by a check instead.
6. Casts are strict. If the publisher sends a value in a new format, the run fails with a clear error instead of loading nulls.

## Landing

| Rule | Detail |
|---|---|
| Selection | Every published column plus `:id`, `:created_at`, `:updated_at` and `:version` |
| Filter on a full load | None |
| Filter on an incremental load | `:updated_at` after the last watermark |
| Order | `:id`, 50,000 rows per page |
| Format | The response body, gzip compressed, not parsed or rewritten |

## Bronze

Notebook `bronze_discharge`, cell `raw_function`

| Rule | Detail |
|---|---|
| Types | Everything is text. The 2021 file sends charges and costs as numbers and the other three as text with commas, so text is the only type that holds all four without loss |
| Missing columns | A column that a file does not have is null, for example `health_service_area` before 2024 |
| New columns | Added to the table automatically |
| Deleted rows | Marked with `is_deleted`, never removed |

## Silver

Notebook `silver_discharge`, cell `clean_discharge`

### Columns renamed by the publisher

| Clean column | Rule |
|---|---|
| `hospital_service_area` | `hospital_service_area`, or `health_service_area` when it is empty (2024) |
| `zip_code_3_digits` | `zip_code_3_digits`, or `zip_code` when it is empty (2024) |

### Spelling that changed between years

| Column | Published | Clean | Rows changed |
|---|---|---|---|
| `hospital_service_area` | `Capital/Adirond` | `Capital/Adirondacks` | 419,580 |
| `hospital_county` | `Manhattan` | `New York` | 1,114,141 |
| `hospital_county` | `St Lawrence` | `Saint Lawrence` | 26,173 |
| `age_group` | `0 to 17`, `18 to 29`, `30 to 49`, `50 to 69` | `0-17`, `18-29`, `30-49`, `50-69` | 4,424,636 |
| `patient_disposition` | `Cancer Center or Children's Hospital` | `Cancer Center or Childrens Hospital` | 5,985 |
| `facility_name` | Mixed case before 2024 | Upper case | All years |
| `ccsr_diagnosis_description`, `ccsr_procedure_description`, `apr_drg_description`, `apr_mdc_description` | Mixed case in some years | Upper case | All years |

### Blanks

| Column | Blank rows | Clean value | Why |
|---|---|---|---|
| `hospital_service_area`, `hospital_county`, `operating_certificate_number`, `permanent_facility_id`, `facility_name` | 21,232 | `Redacted for Confidentiality` | The publisher hides the hospital for sensitive stays, mostly miscarriage, abortion and ectopic pregnancy. It writes this label in `facility_name` and leaves the other columns empty |
| `operating_certificate_number` | 2,020 | `Not Available` | Two hospitals have no certificate number in 2021 and 2022: Cobleskill Regional Hospital and David H. Koch Center For Cancer Care |
| `zip_code_3_digits` | 165,328 | `Redacted for Confidentiality` | The publisher hides areas with fewer than 20,000 people and groups with fewer than 10 discharges |
| `ccsr_procedure_code`, `ccsr_procedure_description` | 2,420,790 | `Not Applicable` | The patient had no procedure |
| `apr_severity_of_illness`, `apr_risk_of_mortality` | 1,699 | `Undetermined` | The 2024 file already uses this word for severity code 0. Earlier files leave it empty |
| `payment_typology_1` | 227 | `Not Available` | Every stay has a payer, but these do not name it |
| `payment_typology_2` | 4,536,952 | `Not Applicable` | There is no second payer |
| `payment_typology_3` | 7,417,305 | `Not Applicable` | There is no third payer |
| `birth_weight` | 7,730,795 | null | The patient is not a newborn |

### Text to number

| Column | Published examples | Rule |
|---|---|---|
| `discharge_year` | `2024` | Cast to INT |
| `length_of_stay` | `4`, `120 +` (2021 to 2023), `120+` (2024) | Remove `+`, cast to INT. `is_length_of_stay_capped` is true for the 8,372 rows that had it |
| `birth_weight` | `3200`, `UNKN` | `UNKN` becomes null (580 rows), then cast to INT |
| `total_charges`, `total_costs` | `46814`, `46814.5`, `46,814.50` | Remove commas, cast to DECIMAL(18, 2) |

### Added columns

`discharge_id`, `patient_id`, `admission_date`, `discharge_date`, `is_length_of_stay_capped`, `is_deleted`, `bronze_loaded_at` and `silver_loaded_at`. Their rules are in the [data dictionary](doc_data_dictionary.md#columns-added-in-silver).

### Filters

| Filter | Reason |
|---|---|
| Only bronze rows written after the last silver load | Incremental load |

There is no other filter. Silver has exactly as many rows as bronze.

## Gold

| Object | Rule |
|---|---|
| Every dimension except `dim_date` | Reads only rows with `is_deleted = false` |
| `dim_date` | Every day from 1 January of the first admission to 31 December of the last discharge |
| `dim_facility` | A hospital keeps one name, the latest. The grain includes the certificate and the county, because facility 001630 is reported under both Nassau and Queens and some hospitals change certificate |
| `dim_diagnosis`, `dim_procedure`, `dim_drg` | One label per code, the latest. This joins, for example, `CORONAVIRUS DISEASE 2019 (COVID-19)` and `COVID-19` |
| `dim_disposition` | Adds `disposition_group` and `is_expired` |
| `dim_payer` | Adds `payer_group` |
| `dim_severity` | Adds `is_severe` |
| `dim_drg` | Adds `is_surgical`, and `service_line`, a plain name for the major diagnostic category |
| `dim_benchmark` | Calculates the expected length of stay, costs and mortality of every kind of case, in its region and in the state |
| `dim_admission_type` | Adds `is_emergency_department` |
| `dim_patient_profile` | Adds `age_group_minimum` and `age_group_maximum` |
| `fact_discharge` | Reads only silver rows written after the last fact load. Rows marked as deleted are removed |

The filters of the reports are:

| Report | Filter | Reason |
|---|---|---|
| `report_facility`, `report_region` | Rows without a hospital are left out | 21,232 stays have no hospital, so they cannot be compared |
| `report_service_line` | Hospitals whose costs are higher than their charges get a `costs_gap` of zero | Their costs look wrong. BronxCare alone would add $619 million in 2024 |
| `report_action` | Only the latest year | A decision is about now |
| `report_ai_driver` | The latest two years, and groups that fill at least 1 percent of the compared rows | Small groups change a lot by chance |
| `report_ai_summary` | The latest year, and at most the largest five hospitals and six services | A short text needs few facts |

The grouping lists are in the [data dictionary](doc_data_dictionary.md#gold-columns).

## What was looked at and left alone

| Finding | Rows | Decision |
|---|---|---|
| Rows whose published values are identical to another row | 16,037 | Kept. Each has its own row id, and two healthy newborns in the same hospital and year can easily look the same once dates and names are removed |
| Costs above charges | 117,787 | Kept and counted by a warning. Hospitals do sometimes bill less than the estimated cost. When it is true for a whole hospital and year, `report_facility` shows `Check cost data` |
| Newborn admission with an age group above `0-17` | 188 | Kept and counted by a warning. Most likely a coding error at the hospital, and the correct side of it is unknown |
| Charges or costs of zero | 3 | Kept |
| Ethnicity `Unknown` | 1,012,683 | Kept as its own category. Its share grows every year, which matters when ethnicity is compared over time |
| A blank second payer with a third payer present | 6 | Kept |

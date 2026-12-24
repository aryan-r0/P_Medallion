# Data quality

## How it works

The cells `check_silver` and `check_gold` write one row per check to `silver.log_quality` and `gold.log_quality` and then stop the run if a critical check failed. Nothing after a failed check is updated, so the report tables keep the last good data, and `report_quality` shows which check failed.

| Level | When it fails |
|---|---|
| `critical` | The run stops |
| `warning` | The run continues and the check shows as Review on the dashboard |

The landing and bronze steps have their own controls, described in [incremental load](doc_incremental_load.md#how-a-load-is-made-safe).

## Checks on silver.clean_discharge

| Check | Level | Rule | Rows failed |
|---|---|---|---|
| `row_count_matches_bronze` | critical | Same number of active rows as bronze | 0 |
| `discharge_id_is_unique` | critical | No duplicate `discharge_id` | 0 |
| `patient_id_is_unique` | critical | No duplicate `patient_id` | 0 |
| `length_of_stay_is_between_1_and_120` | critical | The range the publisher documents | 0 |
| `dates_match_length_of_stay` | critical | Discharge date minus admission date plus one equals the length of stay | 0 |
| `discharge_date_matches_discharge_year` | critical | The synthetic date is in the published year | 0 |
| `total_charges_is_not_negative` | critical | Present and zero or more | 0 |
| `total_costs_is_not_negative` | critical | Present and zero or more | 0 |
| `facility_is_complete` | critical | Region, county and hospital name are filled | 0 |
| `patient_profile_is_complete` | critical | Age group, gender, race and ethnicity are filled | 0 |
| `clinical_code_is_complete` | critical | Diagnosis, DRG, category and severity codes are filled | 0 |
| `admission_and_disposition_are_complete` | critical | Admission type, emergency indicator and disposition are filled | 0 |
| `age_group_is_known` | warning | One of the five known bands | 0 |
| `total_costs_is_not_above_total_charges` | warning | A hospital normally bills more than the cost | 117,787 |
| `newborn_is_in_youngest_age_group` | warning | A newborn admission is in `0-17` | 188 |

## Checks on gold

All 29 are critical.

| Checks | Rule | Rows failed |
|---|---|---|
| `row_count_matches_silver` | The metric view returns as many discharges as silver has active rows | 0 |
| `measures_match_silver` | Discharges, patient days, charges and costs are equal to the cent | 0 |
| `discharge_id_is_unique` | One fact row per discharge | 0 |
| `dim_*_key_is_unique` | 11 checks, one per dimension | 0 |
| `*_key_exists` | 14 checks, one per foreign key. Every fact row finds its dimension row | 0 |
| `expected_values_match_fact` | The expected costs of all stays add up to the real costs, for the region and for the state | 0 |

`measures_match_silver` reads through the metric view, so it proves the whole path from silver to the numbers people see.

## Add a check

Add one `UNION ALL` line in the cell `check_gold`, or one line in the `stack` of the cell `check_silver` and raise its first number by one.

## Comparison with the source

The source API can add up its own rows. These totals were asked from the API on 24 December 2026 and compared with the gold layer. All 24 numbers are equal.

| Year | Discharges | Patient days | Total charges | Total costs | Deaths in hospital | Emergency department stays |
|---|---|---|---|---|---|---|
| 2021 | 2,135,260 | 12,271,080 | 155,521,628,386.94 | 46,751,757,947.85 | 64,806 | 1,335,897 |
| 2022 | 2,103,433 | 12,264,516 | 163,853,668,737.23 | 49,276,538,393.64 | 59,406 | 1,337,271 |
| 2023 | 2,125,754 | 12,287,705 | 177,160,916,833.87 | 53,473,582,088.56 | 53,845 | 1,335,889 |
| 2024 | 2,196,737 | 12,763,611 | 199,080,235,706.71 | 58,030,287,622.95 | 54,460 | 1,377,141 |

## What was run, and where

| Part | How it was tested | Result |
|---|---|---|
| Landing | The real code against the real API, all four datasets | 8,561,184 rows, counts equal to the source |
| Landing, second run | The same command again | All four datasets skipped |
| Bronze to gold | The real queries on all rows with open source Spark 4.2 and Delta 4.4 | All 41 critical checks passed |
| Reports | All 17 on all rows, with local stand-ins for the two AI functions | Every report returns rows. `report_care_path` and `report_patient_mix` hold the same total costs as the fact. The four reasons in `report_cost_driver` add up to the change in total costs of every year |
| Dashboard | Every query of every widget and filter on all rows | All return rows |
| Custom charts | All 25 drawn with the same Vega-Lite library: light, dark, one region, a hospital with 11 stays, and no data at all | All are drawn without an error |
| Genie | All 33 example and benchmark queries on all rows | All run without an error |
| Incremental load and dashboard | `tests` | 13 of 13 tests passed |
| `run_discharge` | All cells against a stand-in for the Databricks workspace, in `tests/test_run.py` | Notebooks run in order. Dashboard and chatbot are created once and linked |

The project has not run in a real Databricks workspace yet. The first run is the first time that these run for real: the serverless environment, the SQL warehouse, the drawing of the dashboard, the AI texts, the AI ranking, and the answers of Genie to free questions.

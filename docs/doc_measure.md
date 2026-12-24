# Measures

The measures are defined in the cell `metric_discharge` of the gold notebook, on top of `gold.view_discharge`. The state reports and the Genie agent read them with `measure(...)`. The hospital reports hold the sums behind the same formulas, so they can be added up for any region or hospital. Changing a formula in that file changes it in the state reports and in Genie at the next run.

```sql
SELECT
  discharge_year,
  measure(discharge_count) AS discharge_count,
  measure(average_costs) AS average_costs
FROM sparcs_dev.gold.metric_discharge
GROUP BY ALL;
```

## Volume

| Measure | Formula | How to read it |
|---|---|---|
| `discharge_count` | `count(1)` | Hospital stays that ended. One person can have several |
| `facility_count` | Distinct `permanent_facility_id`, without redacted rows | Hospitals that reported at least one discharge |
| `patient_day_count` | `sum(length_of_stay)` | Bed days, the workload of a hospital |
| `newborn_count` | Rows with admission type `Newborn` | Births in hospital |

## Length of stay

| Measure | Formula | How to read it |
|---|---|---|
| `average_length_of_stay` | `avg(length_of_stay)` | Days. Slightly low, because the source caps a stay at 120 days |
| `long_stay_rate` | Stays of 30 days or more / all stays | Share of very long stays |

## Money

| Measure | Formula | How to read it |
|---|---|---|
| `total_charges` | `sum(total_charges)` | What hospitals billed, before any discount |
| `total_costs` | `sum(total_costs)` | What the care is estimated to have cost |
| `average_charges` | `avg(total_charges)` | Average bill for one stay |
| `average_costs` | `avg(total_costs)` | Average cost of one stay |
| `average_costs_per_day` | `sum(total_costs) / sum(length_of_stay)` | Cost of one bed day |
| `charge_to_cost_ratio` | `sum(total_charges) / sum(total_costs)` | 3.00 means that hospitals bill three dollars for each dollar of cost |

Charges and costs are not payments. The files do not say what an insurer or a patient paid.

## Outcome and case mix

| Measure | Formula | How to read it |
|---|---|---|
| `death_count` | Disposition `Expired` | Deaths in hospital |
| `mortality_rate` | Disposition `Expired` / all stays | Deaths in hospital. Deaths after discharge are not in the data |
| `severe_rate` | Severity Major or Extreme / all stays | How sick the patients are |
| `emergency_department_rate` | Emergency department indicator `Y` / all stays | Share that came through the emergency department |
| `surgical_rate` | Surgical DRG / all stays | Share of surgical stays |
| `home_discharge_rate` | Disposition group Home or Home Health / all stays | Share that went home |
| `left_against_medical_advice_rate` | Disposition group Left Against Medical Advice / all stays | Share that left before the hospital agreed |
| `average_birth_weight` | `avg(birth_weight)` | Grams, newborns with a known weight |
| `low_birth_weight_rate` | Birth weight under 2,500 grams / newborns with a known weight | The World Health Organization's limit for low birth weight |

Every rate is stored as a fraction between 0 and 1 and shown as a percentage.

## Expected values

A hospital that treats sicker patients should have longer and more expensive stays, so its raw average says little. `gold.dim_benchmark` makes the comparison fair.

1. Take all stays with the same year, region, DRG, major diagnostic category, severity of illness and risk of mortality. Their average is the expected value of such a stay in the region.
2. Do the same without the region. That is the expected value in the state.
3. Give every stay its expected length, costs and risk of dying.
4. Divide what happened by what was expected.

| Measure | Formula | Use it for |
|---|---|---|
| `region_costs_index` | Costs / expected costs in the region | Hospitals, services and groups of patients |
| `region_length_of_stay_index` | Days / expected days in the region | The same |
| `region_mortality_index` | Deaths / expected deaths in the region | The same |
| `state_costs_index` | Costs / expected costs in the state | Regions |
| `state_length_of_stay_index` | Days / expected days in the state | The same |
| `state_mortality_index` | Deaths / expected deaths in the state | The same |

1.00 is the average for the same cases, and 1.20 is 20 percent above it. Hospitals are compared inside their region, because wages and rents differ a lot between New York City and the rest of the state.

An index is a reason to look closer. It does not know about teaching, research, transfers, income or how carefully a hospital records severity, and it is unstable for a hospital with few stays. In `report_facility` and `report_region` the same three measures are called `costs_index`, `length_of_stay_index` and `mortality_index`.

## Report measures

These are calculated in the reports, because they compare years or hospitals.

| Measure | Report | Formula | How to read it |
|---|---|---|---|
| `costs_gap` | `report_service_line`, `report_facility` | Costs minus expected costs of a hospital and service, never below zero. Zero when the costs of the hospital are higher than its charges | Dollars above the regional average. The place to look first, not a promised saving |
| `bed_gap_count` | The same | Days minus expected days, never below zero, divided by 365 | Beds that are filled every day because stays are longer than average |
| `costs_gap_rank` | `report_facility` | Position by `costs_gap` in the year | 1 is the largest gap |
| `costs_change` | `report_cost_driver`, `report_ai_driver` | See [how each report is calculated](doc_report.md#how-each-report-is-calculated) | Dollars that one reason or one group of patients added or removed since last year. The reasons add up, the groups overlap |
| `change_rate` | `report_scorecard` | This year / last year - 1 | Null for the first year |
| `average_costs_growth_rate`, `discharge_count_growth_rate` | `report_facility`, `report_region`, `report_diagnosis` | This year / last year - 1 | Null for the first year |
| `discharge_share_rate`, `costs_share_rate`, `death_share_rate` | `report_diagnosis`, `report_region` | Part / total of the year | The weight of a diagnosis or region |

The dashboard calculates a few more numbers from the report tables:

| Measure | Chart | Formula | How to read it |
|---|---|---|---|
| Costs against the state | County map, heatmap of services | Costs / `state_expected_costs` | 1.20 means 20 percent more than the state average for the same cases |
| Costs at the old price | How much of the growth is price? | Discharges x costs per discharge of the first year | The distance to the real costs is the effect of the price |
| Running share of the gap | Pareto chart | Cost gaps added up from the largest hospital down / whole gap | How few hospitals hold most of the gap |
| Trend | Where is the cost of one day heading? | A straight line through all years, one year longer than the data | Where the line would go if nothing changed. It is not a forecast |
| Rank by costs | Bump chart | Position of a service by total costs in the year | 1 is the most expensive service |

`costs_gap` and `bed_gap_count` measure the same problem in two ways, so do not add one to the other.

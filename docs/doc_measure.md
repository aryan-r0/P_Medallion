# Measures

All measures are defined once, in `src/gold/metric_discharge.yml`, on top of `gold.view_discharge`. The nine metric reports and the Genie agent read them with `measure(...)`. Changing a formula in that file changes it everywhere at the next run.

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
| `mortality_rate` | Disposition `Expired` / all stays | Deaths in hospital. Deaths after discharge are not in the data |
| `severe_rate` | Severity Major or Extreme / all stays | How sick the patients are |
| `emergency_department_rate` | Emergency department indicator `Y` / all stays | Share that came through the emergency department |
| `surgical_rate` | Surgical DRG / all stays | Share of surgical stays |
| `home_discharge_rate` | Disposition group Home or Home Health / all stays | Share that went home |
| `left_against_medical_advice_rate` | Disposition group Left Against Medical Advice / all stays | Share that left before the hospital agreed |
| `average_birth_weight` | `avg(birth_weight)` | Grams, newborns with a known weight |
| `low_birth_weight_rate` | Birth weight under 2,500 grams / newborns with a known weight | The World Health Organization's limit for low birth weight |

Every rate is stored as a fraction between 0 and 1 and shown as a percentage.

## Hospital indexes

`gold.report_facility_benchmark` compares hospitals fairly. A hospital that treats sicker patients should have longer and more expensive stays, so its raw average says little.

1. For each year, DRG and severity of illness with risk of mortality, take the state average. That is the expected value of one stay.
2. Give every stay of a hospital its expected value.
3. Divide what happened by what was expected.

| Measure | Formula |
|---|---|
| `length_of_stay_index` | Days of the hospital / expected days |
| `costs_index` | Costs of the hospital / expected costs |
| `mortality_index` | Deaths in the hospital / expected deaths |

An index of 1.00 is the state average for the same mix of patients, and 1.20 is 20 percent above it. An index is a reason to look closer. It does not adjust for age, income, transfers or how carefully a hospital records severity, and it is unstable for a hospital with few stays, so the dashboard only lists hospitals with 1,000 or more discharges in the year.

## Growth measures

`gold.report_year` adds `discharge_count_growth_rate`, `total_costs_growth_rate` and `average_costs_growth_rate`. Each is this year divided by last year, minus one. They are null for the first year.

`gold.report_payer` adds `discharge_share_rate`, the share of a payer in all discharges of the year.

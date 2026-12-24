USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE VIEW gold.report_year AS
WITH yearly AS (
  SELECT
    discharge_year,
    measure(discharge_count) AS discharge_count,
    measure(facility_count) AS facility_count,
    measure(patient_day_count) AS patient_day_count,
    measure(average_length_of_stay) AS average_length_of_stay,
    measure(total_charges) AS total_charges,
    measure(total_costs) AS total_costs,
    measure(average_charges) AS average_charges,
    measure(average_costs) AS average_costs,
    measure(average_costs_per_day) AS average_costs_per_day,
    measure(charge_to_cost_ratio) AS charge_to_cost_ratio,
    measure(long_stay_rate) AS long_stay_rate,
    measure(mortality_rate) AS mortality_rate,
    measure(severe_rate) AS severe_rate,
    measure(emergency_department_rate) AS emergency_department_rate,
    measure(surgical_rate) AS surgical_rate,
    measure(home_discharge_rate) AS home_discharge_rate,
    measure(left_against_medical_advice_rate) AS left_against_medical_advice_rate,
    measure(newborn_count) AS newborn_count
  FROM gold.metric_discharge
  GROUP BY ALL
)
SELECT
  *,
  try_divide(discharge_count, lag(discharge_count) OVER (ORDER BY discharge_year)) - 1 AS discharge_count_growth_rate,
  try_divide(total_costs, lag(total_costs) OVER (ORDER BY discharge_year)) - 1 AS total_costs_growth_rate,
  try_divide(average_costs, lag(average_costs) OVER (ORDER BY discharge_year)) - 1 AS average_costs_growth_rate
FROM yearly;

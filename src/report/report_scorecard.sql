USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE TABLE gold.report_scorecard AS
WITH yearly AS (
  SELECT
    discharge_year,
    measure(discharge_count) AS discharge_count,
    measure(total_costs) AS total_costs,
    measure(average_costs) AS average_costs,
    measure(average_costs_per_day) AS average_costs_per_day,
    measure(average_length_of_stay) AS average_length_of_stay,
    measure(long_stay_rate) AS long_stay_rate,
    measure(emergency_department_rate) AS emergency_department_rate,
    measure(mortality_rate) AS mortality_rate,
    measure(home_discharge_rate) AS home_discharge_rate,
    measure(left_against_medical_advice_rate) AS left_against_medical_advice_rate
  FROM gold.metric_discharge
  GROUP BY ALL
),
long AS (
  SELECT
    discharge_year,
    stack(10,
      1, 'Growth', 'Discharges', 'count', 'neutral', CAST(discharge_count AS DOUBLE),
      2, 'Finance', 'Total costs', 'billion', 'neutral', CAST(total_costs AS DOUBLE),
      3, 'Finance', 'Average costs per discharge', 'dollar', 'lower', CAST(average_costs AS DOUBLE),
      4, 'Finance', 'Average costs per patient day', 'dollar', 'lower', CAST(average_costs_per_day AS DOUBLE),
      5, 'Operations', 'Average length of stay', 'days', 'lower', average_length_of_stay,
      6, 'Operations', 'Stays of 30 days or more', 'percent', 'lower', long_stay_rate,
      7, 'Operations', 'Arrivals through the emergency department', 'percent', 'neutral', emergency_department_rate,
      8, 'Quality', 'Deaths in hospital', 'percent', 'lower', mortality_rate,
      9, 'Quality', 'Patients who go home', 'percent', 'higher', home_discharge_rate,
      10, 'Quality', 'Patients who leave against advice', 'percent', 'lower', left_against_medical_advice_rate
    ) AS (measure_order, perspective, measure_name, measure_unit, better_direction, measure_value)
  FROM yearly
),
compared AS (
  SELECT
    *,
    lag(measure_value) OVER (PARTITION BY measure_name ORDER BY discharge_year) AS previous_value,
    try_divide(measure_value, lag(measure_value) OVER (PARTITION BY measure_name ORDER BY discharge_year)) - 1 AS change_rate
  FROM long
)
SELECT
  *,
  CASE
    WHEN change_rate IS NULL THEN 'First year'
    WHEN abs(change_rate) < 0.01 THEN 'Stable'
    WHEN better_direction = 'neutral' AND change_rate > 0 THEN 'Higher'
    WHEN better_direction = 'neutral' THEN 'Lower'
    WHEN (better_direction = 'higher') = (change_rate > 0) THEN 'Better'
    ELSE 'Worse'
  END AS measure_status
FROM compared;

USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE TABLE gold.report_region AS
WITH region AS (
  SELECT
    discharge_year,
    hospital_service_area,
    measure(discharge_count) AS discharge_count,
    measure(facility_count) AS facility_count,
    measure(total_costs) AS total_costs,
    measure(average_costs) AS average_costs,
    measure(average_costs_per_day) AS average_costs_per_day,
    measure(average_length_of_stay) AS average_length_of_stay,
    measure(mortality_rate) AS mortality_rate,
    measure(charge_to_cost_ratio) AS charge_to_cost_ratio,
    measure(state_costs_index) AS costs_index,
    measure(state_length_of_stay_index) AS length_of_stay_index,
    measure(state_mortality_index) AS mortality_index
  FROM gold.metric_discharge
  WHERE hospital_service_area <> 'Redacted for Confidentiality'
  GROUP BY ALL
)
SELECT
  *,
  try_divide(total_costs, sum(total_costs) OVER (PARTITION BY discharge_year)) AS costs_share_rate,
  try_divide(discharge_count, lag(discharge_count) OVER region_year) - 1 AS discharge_count_growth_rate,
  try_divide(average_costs, lag(average_costs) OVER region_year) - 1 AS average_costs_growth_rate
FROM region
WINDOW region_year AS (PARTITION BY hospital_service_area ORDER BY discharge_year);

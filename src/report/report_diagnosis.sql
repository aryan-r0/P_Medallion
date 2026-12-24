USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE TABLE gold.report_diagnosis AS
WITH diagnosis AS (
  SELECT
    discharge_year,
    ccsr_diagnosis_code,
    ccsr_diagnosis_description,
    measure(discharge_count) AS discharge_count,
    measure(total_costs) AS total_costs,
    measure(average_costs) AS average_costs,
    measure(average_length_of_stay) AS average_length_of_stay,
    measure(death_count) AS death_count,
    measure(mortality_rate) AS mortality_rate
  FROM gold.metric_discharge
  GROUP BY ALL
)
SELECT
  *,
  try_divide(discharge_count, sum(discharge_count) OVER year) AS discharge_share_rate,
  try_divide(total_costs, sum(total_costs) OVER year) AS costs_share_rate,
  try_divide(death_count, sum(death_count) OVER year) AS death_share_rate,
  discharge_count - lag(discharge_count) OVER diagnosis_year AS discharge_count_change,
  try_divide(discharge_count, lag(discharge_count) OVER diagnosis_year) - 1 AS discharge_count_growth_rate
FROM diagnosis
WINDOW
  year AS (PARTITION BY discharge_year),
  diagnosis_year AS (PARTITION BY ccsr_diagnosis_code ORDER BY discharge_year);

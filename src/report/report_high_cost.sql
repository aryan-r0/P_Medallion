USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE TABLE gold.report_high_cost AS
WITH ranked AS (
  SELECT
    *,
    percent_rank() OVER (PARTITION BY discharge_year ORDER BY total_costs DESC) AS costs_rank
  FROM gold.view_discharge
)
SELECT
  discharge_year,
  hospital_service_area,
  hospital_county,
  permanent_facility_id,
  facility_name,
  CASE
    WHEN costs_rank < 0.01 THEN 'Top 1%'
    WHEN costs_rank < 0.05 THEN 'Next 4%'
    WHEN costs_rank < 0.20 THEN 'Next 15%'
    ELSE 'Other 80%'
  END AS costs_group,
  count(1) AS discharge_count,
  sum(length_of_stay) AS patient_day_count,
  sum(total_costs) AS total_costs
FROM ranked
GROUP BY ALL;

USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE VIEW gold.report_newborn AS
SELECT
  discharge_year,
  hospital_service_area,
  measure(newborn_count) AS newborn_count,
  measure(average_birth_weight) AS average_birth_weight,
  measure(low_birth_weight_rate) AS low_birth_weight_rate
FROM gold.metric_discharge
GROUP BY ALL;

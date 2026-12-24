USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE TABLE gold.report_payer AS
SELECT
  discharge_year,
  hospital_service_area,
  hospital_county,
  permanent_facility_id,
  facility_name,
  payer_group_1 AS payer_group,
  count(1) AS discharge_count,
  sum(length_of_stay) AS patient_day_count,
  sum(total_charges) AS total_charges,
  sum(total_costs) AS total_costs
FROM gold.view_discharge
GROUP BY ALL;

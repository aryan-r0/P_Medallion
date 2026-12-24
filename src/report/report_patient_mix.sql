USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE TABLE gold.report_patient_mix AS
SELECT
  discharge_year,
  hospital_service_area,
  hospital_county,
  permanent_facility_id,
  facility_name,
  age_group,
  gender,
  apr_severity_of_illness AS severity_of_illness,
  is_emergency_department,
  is_severe,
  count(1) AS discharge_count,
  sum(length_of_stay) AS patient_day_count,
  sum(total_costs) AS total_costs,
  count_if(is_expired) AS death_count
FROM gold.view_discharge
GROUP BY ALL;

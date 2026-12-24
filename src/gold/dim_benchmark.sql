USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.dim_benchmark BY NAME
WITH peer AS (
  SELECT
    discharge_year,
    hospital_service_area,
    apr_drg_code,
    apr_mdc_code,
    apr_severity_of_illness_code,
    apr_risk_of_mortality,
    count(1) AS discharge_count,
    sum(length_of_stay) AS patient_day_count,
    CAST(sum(total_costs) AS DOUBLE) AS total_costs,
    count_if(patient_disposition = 'Expired') AS death_count
  FROM silver.clean_discharge
  WHERE NOT is_deleted
  GROUP BY ALL
)
SELECT
  xxhash64(discharge_year, hospital_service_area, apr_drg_code, apr_mdc_code, apr_severity_of_illness_code, apr_risk_of_mortality) AS benchmark_key,
  discharge_year,
  hospital_service_area,
  apr_drg_code,
  apr_mdc_code,
  apr_severity_of_illness_code,
  apr_risk_of_mortality,
  patient_day_count / discharge_count AS region_expected_length_of_stay,
  total_costs / discharge_count AS region_expected_costs,
  death_count / discharge_count AS region_expected_mortality,
  sum(patient_day_count) OVER state / sum(discharge_count) OVER state AS state_expected_length_of_stay,
  sum(total_costs) OVER state / sum(discharge_count) OVER state AS state_expected_costs,
  sum(death_count) OVER state / sum(discharge_count) OVER state AS state_expected_mortality
FROM peer
WINDOW state AS (PARTITION BY discharge_year, apr_drg_code, apr_mdc_code, apr_severity_of_illness_code, apr_risk_of_mortality);

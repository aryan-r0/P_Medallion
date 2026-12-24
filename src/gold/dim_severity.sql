USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.dim_severity BY NAME
SELECT DISTINCT
  xxhash64(apr_severity_of_illness_code, apr_risk_of_mortality) AS severity_key,
  apr_severity_of_illness_code,
  apr_severity_of_illness,
  apr_risk_of_mortality,
  apr_severity_of_illness IN ('Major', 'Extreme') AS is_severe
FROM silver.clean_discharge
WHERE NOT is_deleted;

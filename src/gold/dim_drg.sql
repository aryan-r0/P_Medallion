USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.dim_drg BY NAME
SELECT DISTINCT
  xxhash64(apr_drg_code, apr_mdc_code) AS drg_key,
  apr_drg_code,
  max_by(apr_drg_description, discharge_year) OVER (PARTITION BY apr_drg_code) AS apr_drg_description,
  apr_mdc_code,
  max_by(apr_mdc_description, discharge_year) OVER (PARTITION BY apr_mdc_code) AS apr_mdc_description,
  max_by(apr_medical_surgical, discharge_year) OVER (PARTITION BY apr_drg_code) AS apr_medical_surgical,
  max_by(apr_medical_surgical = 'Surgical', discharge_year) OVER (PARTITION BY apr_drg_code) AS is_surgical
FROM (
  SELECT DISTINCT
    discharge_year,
    apr_drg_code,
    apr_drg_description,
    apr_mdc_code,
    apr_mdc_description,
    apr_medical_surgical
  FROM silver.clean_discharge
  WHERE NOT is_deleted
);

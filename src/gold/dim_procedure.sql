USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.dim_procedure BY NAME
SELECT
  xxhash64(ccsr_procedure_code) AS procedure_key,
  ccsr_procedure_code,
  max_by(ccsr_procedure_description, discharge_year) AS ccsr_procedure_description
FROM silver.clean_discharge
WHERE NOT is_deleted
GROUP BY ccsr_procedure_code;

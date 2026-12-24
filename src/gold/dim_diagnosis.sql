USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.dim_diagnosis BY NAME
SELECT
  xxhash64(ccsr_diagnosis_code) AS diagnosis_key,
  ccsr_diagnosis_code,
  max_by(ccsr_diagnosis_description, discharge_year) AS ccsr_diagnosis_description
FROM silver.clean_discharge
WHERE NOT is_deleted
GROUP BY ccsr_diagnosis_code;

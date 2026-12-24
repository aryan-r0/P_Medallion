USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.dim_admission_type BY NAME
SELECT DISTINCT
  xxhash64(type_of_admission, emergency_department_indicator) AS admission_type_key,
  type_of_admission,
  emergency_department_indicator,
  emergency_department_indicator = 'Y' AS is_emergency_department
FROM silver.clean_discharge
WHERE NOT is_deleted;

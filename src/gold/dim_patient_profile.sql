USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.dim_patient_profile BY NAME
SELECT DISTINCT
  xxhash64(age_group, gender, race, ethnicity, zip_code_3_digits) AS patient_profile_key,
  age_group,
  CAST(regexp_extract(age_group, '^([0-9]+)', 1) AS INT) AS age_group_minimum,
  CAST(nullif(regexp_extract(age_group, '-([0-9]+)$', 1), '') AS INT) AS age_group_maximum,
  gender,
  race,
  ethnicity,
  zip_code_3_digits
FROM silver.clean_discharge
WHERE NOT is_deleted;

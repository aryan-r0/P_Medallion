USE CATALOG IDENTIFIER(:catalog);

MERGE INTO gold.fact_discharge AS target
USING (
  SELECT
    discharge_id,
    patient_id,
    discharge_year,
    CAST(date_format(admission_date, 'yyyyMMdd') AS INT) AS admission_date_key,
    CAST(date_format(discharge_date, 'yyyyMMdd') AS INT) AS discharge_date_key,
    xxhash64(permanent_facility_id, operating_certificate_number, hospital_county) AS facility_key,
    xxhash64(age_group, gender, race, ethnicity, zip_code_3_digits) AS patient_profile_key,
    xxhash64(type_of_admission, emergency_department_indicator) AS admission_type_key,
    xxhash64(patient_disposition) AS disposition_key,
    xxhash64(ccsr_diagnosis_code) AS diagnosis_key,
    xxhash64(ccsr_procedure_code) AS procedure_key,
    xxhash64(apr_drg_code, apr_mdc_code) AS drg_key,
    xxhash64(apr_severity_of_illness_code, apr_risk_of_mortality) AS severity_key,
    xxhash64(discharge_year, hospital_service_area, apr_drg_code, apr_mdc_code, apr_severity_of_illness_code, apr_risk_of_mortality) AS benchmark_key,
    xxhash64(payment_typology_1) AS payer_1_key,
    xxhash64(payment_typology_2) AS payer_2_key,
    xxhash64(payment_typology_3) AS payer_3_key,
    length_of_stay,
    is_length_of_stay_capped,
    birth_weight,
    total_charges,
    total_costs,
    silver_loaded_at,
    is_deleted
  FROM silver.clean_discharge
  WHERE silver_loaded_at > (
    SELECT coalesce(max(silver_loaded_at), TIMESTAMP '1900-01-01')
    FROM gold.fact_discharge
  )
) AS source
ON target.discharge_id = source.discharge_id
WHEN MATCHED AND source.is_deleted THEN DELETE
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED AND NOT source.is_deleted THEN INSERT *;

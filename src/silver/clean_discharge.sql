USE CATALOG IDENTIFIER(:catalog);

MERGE INTO silver.clean_discharge AS target
USING (
  WITH changed AS (
    SELECT
      *,
      sha2(concat(source_dataset_id, source_row_id), 256) AS row_hash,
      CAST(replace(length_of_stay, '+', '') AS INT) AS length_of_stay_days,
      make_date(CAST(discharge_year AS INT), 1, 1) AS first_day_of_year,
      permanent_facility_id IS NULL AS is_facility_redacted
    FROM bronze.raw_discharge
    WHERE bronze_loaded_at > (
      SELECT coalesce(max(bronze_loaded_at), TIMESTAMP '1900-01-01')
      FROM silver.clean_discharge
    )
  ),
  dated AS (
    SELECT
      *,
      date_add(
        first_day_of_year,
        CAST(pmod(xxhash64(row_hash), datediff(add_months(first_day_of_year, 12), first_day_of_year)) AS INT)
      ) AS synthetic_discharge_date
    FROM changed
  )
  SELECT
    concat('DIS-', discharge_year, '-', upper(left(row_hash, 16))) AS discharge_id,
    concat('PAT-', upper(right(row_hash, 16))) AS patient_id,
    source_dataset_id,
    source_row_id,
    CAST(discharge_year AS INT) AS discharge_year,
    date_sub(synthetic_discharge_date, length_of_stay_days - 1) AS admission_date,
    synthetic_discharge_date AS discharge_date,
    length_of_stay_days AS length_of_stay,
    endswith(length_of_stay, '+') AS is_length_of_stay_capped,
    CASE
      WHEN is_facility_redacted THEN 'Redacted for Confidentiality'
      WHEN hospital_service_area = 'Capital/Adirond' THEN 'Capital/Adirondacks'
      ELSE coalesce(hospital_service_area, health_service_area)
    END AS hospital_service_area,
    health_service_area,
    CASE
      WHEN is_facility_redacted THEN 'Redacted for Confidentiality'
      WHEN hospital_county = 'Manhattan' THEN 'New York'
      WHEN hospital_county = 'St Lawrence' THEN 'Saint Lawrence'
      ELSE hospital_county
    END AS hospital_county,
    CASE
      WHEN is_facility_redacted THEN 'Redacted for Confidentiality'
      ELSE coalesce(operating_certificate_number, 'Not Available')
    END AS operating_certificate_number,
    coalesce(permanent_facility_id, 'Redacted for Confidentiality') AS permanent_facility_id,
    CASE
      WHEN is_facility_redacted THEN 'Redacted for Confidentiality'
      ELSE upper(facility_name)
    END AS facility_name,
    replace(age_group, ' to ', '-') AS age_group,
    coalesce(zip_code_3_digits, zip_code, 'Redacted for Confidentiality') AS zip_code_3_digits,
    zip_code,
    gender,
    race,
    ethnicity,
    type_of_admission,
    emergency_department_indicator,
    replace(patient_disposition, 'Children\'s', 'Childrens') AS patient_disposition,
    ccsr_diagnosis_code,
    upper(ccsr_diagnosis_description) AS ccsr_diagnosis_description,
    coalesce(ccsr_procedure_code, 'Not Applicable') AS ccsr_procedure_code,
    coalesce(upper(ccsr_procedure_description), 'Not Applicable') AS ccsr_procedure_description,
    apr_drg_code,
    upper(apr_drg_description) AS apr_drg_description,
    apr_mdc_code,
    upper(apr_mdc_description) AS apr_mdc_description,
    apr_severity_of_illness_code,
    coalesce(apr_severity_of_illness, 'Undetermined') AS apr_severity_of_illness,
    coalesce(apr_risk_of_mortality, 'Undetermined') AS apr_risk_of_mortality,
    apr_medical_surgical,
    coalesce(payment_typology_1, 'Not Available') AS payment_typology_1,
    coalesce(payment_typology_2, 'Not Applicable') AS payment_typology_2,
    coalesce(payment_typology_3, 'Not Applicable') AS payment_typology_3,
    CAST(nullif(birth_weight, 'UNKN') AS INT) AS birth_weight,
    CAST(replace(total_charges, ',', '') AS DECIMAL(18, 2)) AS total_charges,
    CAST(replace(total_costs, ',', '') AS DECIMAL(18, 2)) AS total_costs,
    is_deleted,
    bronze_loaded_at,
    current_timestamp() AS silver_loaded_at
  FROM dated
) AS source
ON target.discharge_id = source.discharge_id
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;

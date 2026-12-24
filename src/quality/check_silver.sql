USE CATALOG IDENTIFIER(:catalog);

INSERT INTO audit.log_quality BY NAME
SELECT
  'silver.clean_discharge' AS table_name,
  check_level,
  check_name,
  failed_row_count,
  failed_row_count = 0 AS is_passed,
  current_timestamp() AS checked_at
FROM (
  SELECT stack(
    15,
    'critical', 'row_count_matches_bronze', abs(count(1) - (SELECT count(1) FROM bronze.raw_discharge WHERE NOT is_deleted)),
    'critical', 'discharge_id_is_unique', count(1) - count(DISTINCT discharge_id),
    'critical', 'patient_id_is_unique', count(1) - count(DISTINCT patient_id),
    'critical', 'length_of_stay_is_between_1_and_120', count_if(length_of_stay IS NULL OR length_of_stay NOT BETWEEN 1 AND 120),
    'critical', 'dates_match_length_of_stay', count_if(datediff(discharge_date, admission_date) + 1 IS DISTINCT FROM length_of_stay),
    'critical', 'discharge_date_matches_discharge_year', count_if(year(discharge_date) IS DISTINCT FROM discharge_year),
    'critical', 'total_charges_is_not_negative', count_if(total_charges IS NULL OR total_charges < 0),
    'critical', 'total_costs_is_not_negative', count_if(total_costs IS NULL OR total_costs < 0),
    'critical', 'facility_is_complete', count_if(hospital_service_area IS NULL OR hospital_county IS NULL OR facility_name IS NULL),
    'critical', 'patient_profile_is_complete', count_if(age_group IS NULL OR gender IS NULL OR race IS NULL OR ethnicity IS NULL),
    'critical', 'clinical_code_is_complete', count_if(ccsr_diagnosis_code IS NULL OR apr_drg_code IS NULL OR apr_mdc_code IS NULL OR apr_severity_of_illness_code IS NULL),
    'critical', 'admission_and_disposition_are_complete', count_if(type_of_admission IS NULL OR emergency_department_indicator IS NULL OR patient_disposition IS NULL),
    'warning', 'age_group_is_known', count_if(age_group NOT IN ('0-17', '18-29', '30-49', '50-69', '70 or Older')),
    'warning', 'total_costs_is_not_above_total_charges', count_if(total_costs > total_charges),
    'warning', 'newborn_is_in_youngest_age_group', count_if(type_of_admission = 'Newborn' AND age_group <> '0-17')
  ) AS (check_level, check_name, failed_row_count)
  FROM silver.clean_discharge
  WHERE NOT is_deleted
);

SELECT assert_true(count(1) = 0, concat('Failed checks: ', concat_ws(', ', collect_list(check_name))))
FROM audit.log_quality
WHERE check_level = 'critical'
  AND NOT is_passed
  AND table_name = 'silver.clean_discharge'
  AND checked_at = (SELECT max(checked_at) FROM audit.log_quality WHERE table_name = 'silver.clean_discharge');

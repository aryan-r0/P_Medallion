USE CATALOG IDENTIFIER(:catalog);

INSERT INTO audit.log_quality BY NAME
WITH silver_total AS (
  SELECT
    count(1) AS discharge_count,
    sum(length_of_stay) AS patient_day_count,
    sum(total_charges) AS total_charges,
    sum(total_costs) AS total_costs
  FROM silver.clean_discharge
  WHERE NOT is_deleted
),
gold_total AS (
  SELECT
    measure(discharge_count) AS discharge_count,
    measure(patient_day_count) AS patient_day_count,
    measure(total_charges) AS total_charges,
    measure(total_costs) AS total_costs
  FROM gold.metric_discharge
),
benchmark_total AS (
  SELECT
    measure(region_costs_index) AS region_costs_index,
    measure(state_costs_index) AS state_costs_index
  FROM gold.metric_discharge
),
result AS (
  SELECT 'row_count_matches_silver' AS check_name, abs(gold_total.discharge_count - silver_total.discharge_count) AS failed_row_count FROM gold_total CROSS JOIN silver_total
  UNION ALL
  SELECT 'measures_match_silver', count_if(struct(gold_total.*) IS DISTINCT FROM struct(silver_total.*)) FROM gold_total CROSS JOIN silver_total
  UNION ALL
  SELECT 'discharge_id_is_unique', count(1) - count(DISTINCT discharge_id) FROM gold.fact_discharge
  UNION ALL
  SELECT 'dim_date_key_is_unique', count(1) - count(DISTINCT date_key) FROM gold.dim_date
  UNION ALL
  SELECT 'dim_facility_key_is_unique', count(1) - count(DISTINCT facility_key) FROM gold.dim_facility
  UNION ALL
  SELECT 'dim_patient_profile_key_is_unique', count(1) - count(DISTINCT patient_profile_key) FROM gold.dim_patient_profile
  UNION ALL
  SELECT 'dim_admission_type_key_is_unique', count(1) - count(DISTINCT admission_type_key) FROM gold.dim_admission_type
  UNION ALL
  SELECT 'dim_disposition_key_is_unique', count(1) - count(DISTINCT disposition_key) FROM gold.dim_disposition
  UNION ALL
  SELECT 'dim_diagnosis_key_is_unique', count(1) - count(DISTINCT diagnosis_key) FROM gold.dim_diagnosis
  UNION ALL
  SELECT 'dim_procedure_key_is_unique', count(1) - count(DISTINCT procedure_key) FROM gold.dim_procedure
  UNION ALL
  SELECT 'dim_drg_key_is_unique', count(1) - count(DISTINCT drg_key) FROM gold.dim_drg
  UNION ALL
  SELECT 'dim_severity_key_is_unique', count(1) - count(DISTINCT severity_key) FROM gold.dim_severity
  UNION ALL
  SELECT 'dim_benchmark_key_is_unique', count(1) - count(DISTINCT benchmark_key) FROM gold.dim_benchmark
  UNION ALL
  SELECT 'dim_payer_key_is_unique', count(1) - count(DISTINCT payer_key) FROM gold.dim_payer
  UNION ALL
  SELECT 'admission_date_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_date ON admission_date_key = date_key
  UNION ALL
  SELECT 'discharge_date_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_date ON discharge_date_key = date_key
  UNION ALL
  SELECT 'facility_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_facility USING (facility_key)
  UNION ALL
  SELECT 'patient_profile_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_patient_profile USING (patient_profile_key)
  UNION ALL
  SELECT 'admission_type_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_admission_type USING (admission_type_key)
  UNION ALL
  SELECT 'disposition_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_disposition USING (disposition_key)
  UNION ALL
  SELECT 'diagnosis_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_diagnosis USING (diagnosis_key)
  UNION ALL
  SELECT 'procedure_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_procedure USING (procedure_key)
  UNION ALL
  SELECT 'drg_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_drg USING (drg_key)
  UNION ALL
  SELECT 'severity_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_severity USING (severity_key)
  UNION ALL
  SELECT 'benchmark_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_benchmark USING (benchmark_key)
  UNION ALL
  SELECT 'expected_values_match_fact', count_if(abs(region_costs_index - 1) > 0.000001 OR abs(state_costs_index - 1) > 0.000001) FROM benchmark_total
  UNION ALL
  SELECT 'payer_1_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_payer ON payer_1_key = payer_key
  UNION ALL
  SELECT 'payer_2_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_payer ON payer_2_key = payer_key
  UNION ALL
  SELECT 'payer_3_key_exists', count(1) FROM gold.fact_discharge ANTI JOIN gold.dim_payer ON payer_3_key = payer_key
)
SELECT
  'gold.fact_discharge' AS table_name,
  'critical' AS check_level,
  check_name,
  failed_row_count,
  failed_row_count = 0 AS is_passed,
  current_timestamp() AS checked_at
FROM result;

SELECT assert_true(count(1) = 0, concat('Failed checks: ', concat_ws(', ', collect_list(check_name))))
FROM audit.log_quality
WHERE check_level = 'critical'
  AND NOT is_passed
  AND table_name = 'gold.fact_discharge'
  AND checked_at = (SELECT max(checked_at) FROM audit.log_quality WHERE table_name = 'gold.fact_discharge');

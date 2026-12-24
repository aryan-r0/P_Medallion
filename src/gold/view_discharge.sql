USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE VIEW gold.view_discharge AS
SELECT
  fact.discharge_id,
  fact.patient_id,
  fact.discharge_year,
  admission_date.calendar_date AS admission_date,
  discharge_date.calendar_date AS discharge_date,
  facility.permanent_facility_id,
  facility.facility_name,
  facility.operating_certificate_number,
  facility.hospital_county,
  facility.hospital_service_area,
  patient_profile.age_group,
  patient_profile.age_group_minimum,
  patient_profile.age_group_maximum,
  patient_profile.gender,
  patient_profile.race,
  patient_profile.ethnicity,
  patient_profile.zip_code_3_digits,
  admission_type.type_of_admission,
  admission_type.emergency_department_indicator,
  admission_type.is_emergency_department,
  disposition.patient_disposition,
  disposition.disposition_group,
  disposition.is_expired,
  diagnosis.ccsr_diagnosis_code,
  diagnosis.ccsr_diagnosis_description,
  procedure.ccsr_procedure_code,
  procedure.ccsr_procedure_description,
  drg.apr_drg_code,
  drg.apr_drg_description,
  drg.apr_mdc_code,
  drg.apr_mdc_description,
  drg.service_line,
  drg.apr_medical_surgical,
  drg.is_surgical,
  severity.apr_severity_of_illness_code,
  severity.apr_severity_of_illness,
  severity.apr_risk_of_mortality,
  severity.is_severe,
  payer_1.payment_typology AS payment_typology_1,
  payer_1.payer_group AS payer_group_1,
  payer_2.payment_typology AS payment_typology_2,
  payer_2.payer_group AS payer_group_2,
  payer_3.payment_typology AS payment_typology_3,
  payer_3.payer_group AS payer_group_3,
  fact.length_of_stay,
  fact.is_length_of_stay_capped,
  fact.birth_weight,
  fact.total_charges,
  fact.total_costs,
  benchmark.region_expected_length_of_stay,
  benchmark.region_expected_costs,
  benchmark.region_expected_mortality,
  benchmark.state_expected_length_of_stay,
  benchmark.state_expected_costs,
  benchmark.state_expected_mortality
FROM gold.fact_discharge AS fact
LEFT JOIN gold.dim_date AS admission_date ON fact.admission_date_key = admission_date.date_key
LEFT JOIN gold.dim_date AS discharge_date ON fact.discharge_date_key = discharge_date.date_key
LEFT JOIN gold.dim_facility AS facility ON fact.facility_key = facility.facility_key
LEFT JOIN gold.dim_patient_profile AS patient_profile ON fact.patient_profile_key = patient_profile.patient_profile_key
LEFT JOIN gold.dim_admission_type AS admission_type ON fact.admission_type_key = admission_type.admission_type_key
LEFT JOIN gold.dim_disposition AS disposition ON fact.disposition_key = disposition.disposition_key
LEFT JOIN gold.dim_diagnosis AS diagnosis ON fact.diagnosis_key = diagnosis.diagnosis_key
LEFT JOIN gold.dim_procedure AS procedure ON fact.procedure_key = procedure.procedure_key
LEFT JOIN gold.dim_drg AS drg ON fact.drg_key = drg.drg_key
LEFT JOIN gold.dim_severity AS severity ON fact.severity_key = severity.severity_key
LEFT JOIN gold.dim_benchmark AS benchmark ON fact.benchmark_key = benchmark.benchmark_key
LEFT JOIN gold.dim_payer AS payer_1 ON fact.payer_1_key = payer_1.payer_key
LEFT JOIN gold.dim_payer AS payer_2 ON fact.payer_2_key = payer_2.payer_key
LEFT JOIN gold.dim_payer AS payer_3 ON fact.payer_3_key = payer_3.payer_key;

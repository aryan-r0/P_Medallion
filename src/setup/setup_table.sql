USE CATALOG IDENTIFIER(:catalog);

CREATE TABLE IF NOT EXISTS audit.log_load (
  source_dataset_id STRING,
  load_id STRING,
  load_type STRING,
  landed_row_count BIGINT,
  source_row_count BIGINT,
  source_updated_at TIMESTAMP,
  loaded_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS audit.log_quality (
  table_name STRING,
  check_level STRING,
  check_name STRING,
  failed_row_count BIGINT,
  is_passed BOOLEAN,
  checked_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS bronze.raw_discharge (
  source_dataset_id STRING,
  source_row_id STRING,
  source_row_version STRING,
  source_created_at STRING,
  source_updated_at STRING,
  hospital_service_area STRING,
  health_service_area STRING,
  hospital_county STRING,
  operating_certificate_number STRING,
  permanent_facility_id STRING,
  facility_name STRING,
  age_group STRING,
  zip_code_3_digits STRING,
  zip_code STRING,
  gender STRING,
  race STRING,
  ethnicity STRING,
  length_of_stay STRING,
  type_of_admission STRING,
  patient_disposition STRING,
  discharge_year STRING,
  ccsr_diagnosis_code STRING,
  ccsr_diagnosis_description STRING,
  ccsr_procedure_code STRING,
  ccsr_procedure_description STRING,
  apr_drg_code STRING,
  apr_drg_description STRING,
  apr_mdc_code STRING,
  apr_mdc_description STRING,
  apr_severity_of_illness_code STRING,
  apr_severity_of_illness STRING,
  apr_risk_of_mortality STRING,
  apr_medical_surgical STRING,
  payment_typology_1 STRING,
  payment_typology_2 STRING,
  payment_typology_3 STRING,
  birth_weight STRING,
  emergency_department_indicator STRING,
  total_charges STRING,
  total_costs STRING,
  load_id STRING,
  is_deleted BOOLEAN,
  bronze_loaded_at TIMESTAMP
)
CLUSTER BY (source_dataset_id);

CREATE TABLE IF NOT EXISTS silver.clean_discharge (
  discharge_id STRING,
  patient_id STRING,
  source_dataset_id STRING,
  source_row_id STRING,
  discharge_year INT,
  admission_date DATE,
  discharge_date DATE,
  length_of_stay INT,
  is_length_of_stay_capped BOOLEAN,
  hospital_service_area STRING,
  health_service_area STRING,
  hospital_county STRING,
  operating_certificate_number STRING,
  permanent_facility_id STRING,
  facility_name STRING,
  age_group STRING,
  zip_code_3_digits STRING,
  zip_code STRING,
  gender STRING,
  race STRING,
  ethnicity STRING,
  type_of_admission STRING,
  emergency_department_indicator STRING,
  patient_disposition STRING,
  ccsr_diagnosis_code STRING,
  ccsr_diagnosis_description STRING,
  ccsr_procedure_code STRING,
  ccsr_procedure_description STRING,
  apr_drg_code STRING,
  apr_drg_description STRING,
  apr_mdc_code STRING,
  apr_mdc_description STRING,
  apr_severity_of_illness_code STRING,
  apr_severity_of_illness STRING,
  apr_risk_of_mortality STRING,
  apr_medical_surgical STRING,
  payment_typology_1 STRING,
  payment_typology_2 STRING,
  payment_typology_3 STRING,
  birth_weight INT,
  total_charges DECIMAL(18, 2),
  total_costs DECIMAL(18, 2),
  is_deleted BOOLEAN,
  bronze_loaded_at TIMESTAMP,
  silver_loaded_at TIMESTAMP
)
CLUSTER BY (discharge_year);

CREATE TABLE IF NOT EXISTS gold.dim_date (
  date_key INT NOT NULL,
  calendar_date DATE,
  calendar_year INT,
  calendar_quarter INT,
  calendar_month INT,
  month_name STRING,
  day_of_week INT,
  day_name STRING,
  is_weekend BOOLEAN,
  CONSTRAINT pk_dim_date PRIMARY KEY (date_key) RELY
);

CREATE TABLE IF NOT EXISTS gold.dim_facility (
  facility_key BIGINT NOT NULL,
  permanent_facility_id STRING,
  facility_name STRING,
  operating_certificate_number STRING,
  hospital_county STRING,
  hospital_service_area STRING,
  CONSTRAINT pk_dim_facility PRIMARY KEY (facility_key) RELY
);

CREATE TABLE IF NOT EXISTS gold.dim_patient_profile (
  patient_profile_key BIGINT NOT NULL,
  age_group STRING,
  age_group_minimum INT,
  age_group_maximum INT,
  gender STRING,
  race STRING,
  ethnicity STRING,
  zip_code_3_digits STRING,
  CONSTRAINT pk_dim_patient_profile PRIMARY KEY (patient_profile_key) RELY
);

CREATE TABLE IF NOT EXISTS gold.dim_admission_type (
  admission_type_key BIGINT NOT NULL,
  type_of_admission STRING,
  emergency_department_indicator STRING,
  is_emergency_department BOOLEAN,
  CONSTRAINT pk_dim_admission_type PRIMARY KEY (admission_type_key) RELY
);

CREATE TABLE IF NOT EXISTS gold.dim_disposition (
  disposition_key BIGINT NOT NULL,
  patient_disposition STRING,
  disposition_group STRING,
  is_expired BOOLEAN,
  CONSTRAINT pk_dim_disposition PRIMARY KEY (disposition_key) RELY
);

CREATE TABLE IF NOT EXISTS gold.dim_diagnosis (
  diagnosis_key BIGINT NOT NULL,
  ccsr_diagnosis_code STRING,
  ccsr_diagnosis_description STRING,
  CONSTRAINT pk_dim_diagnosis PRIMARY KEY (diagnosis_key) RELY
);

CREATE TABLE IF NOT EXISTS gold.dim_procedure (
  procedure_key BIGINT NOT NULL,
  ccsr_procedure_code STRING,
  ccsr_procedure_description STRING,
  CONSTRAINT pk_dim_procedure PRIMARY KEY (procedure_key) RELY
);

CREATE TABLE IF NOT EXISTS gold.dim_drg (
  drg_key BIGINT NOT NULL,
  apr_drg_code STRING,
  apr_drg_description STRING,
  apr_mdc_code STRING,
  apr_mdc_description STRING,
  service_line STRING,
  apr_medical_surgical STRING,
  is_surgical BOOLEAN,
  CONSTRAINT pk_dim_drg PRIMARY KEY (drg_key) RELY
);

CREATE TABLE IF NOT EXISTS gold.dim_severity (
  severity_key BIGINT NOT NULL,
  apr_severity_of_illness_code STRING,
  apr_severity_of_illness STRING,
  apr_risk_of_mortality STRING,
  is_severe BOOLEAN,
  CONSTRAINT pk_dim_severity PRIMARY KEY (severity_key) RELY
);

CREATE TABLE IF NOT EXISTS gold.dim_benchmark (
  benchmark_key BIGINT NOT NULL,
  discharge_year INT,
  hospital_service_area STRING,
  apr_drg_code STRING,
  apr_mdc_code STRING,
  apr_severity_of_illness_code STRING,
  apr_risk_of_mortality STRING,
  region_expected_length_of_stay DOUBLE,
  region_expected_costs DOUBLE,
  region_expected_mortality DOUBLE,
  state_expected_length_of_stay DOUBLE,
  state_expected_costs DOUBLE,
  state_expected_mortality DOUBLE,
  CONSTRAINT pk_dim_benchmark PRIMARY KEY (benchmark_key) RELY
);

CREATE TABLE IF NOT EXISTS gold.dim_payer (
  payer_key BIGINT NOT NULL,
  payment_typology STRING,
  payer_group STRING,
  CONSTRAINT pk_dim_payer PRIMARY KEY (payer_key) RELY
);

CREATE TABLE IF NOT EXISTS gold.fact_discharge (
  discharge_id STRING NOT NULL,
  patient_id STRING,
  discharge_year INT,
  admission_date_key INT,
  discharge_date_key INT,
  facility_key BIGINT,
  patient_profile_key BIGINT,
  admission_type_key BIGINT,
  disposition_key BIGINT,
  diagnosis_key BIGINT,
  procedure_key BIGINT,
  drg_key BIGINT,
  severity_key BIGINT,
  benchmark_key BIGINT,
  payer_1_key BIGINT,
  payer_2_key BIGINT,
  payer_3_key BIGINT,
  length_of_stay INT,
  is_length_of_stay_capped BOOLEAN,
  birth_weight INT,
  total_charges DECIMAL(18, 2),
  total_costs DECIMAL(18, 2),
  silver_loaded_at TIMESTAMP,
  CONSTRAINT pk_fact_discharge PRIMARY KEY (discharge_id) RELY,
  CONSTRAINT fk_fact_discharge_admission_date FOREIGN KEY (admission_date_key) REFERENCES gold.dim_date (date_key),
  CONSTRAINT fk_fact_discharge_discharge_date FOREIGN KEY (discharge_date_key) REFERENCES gold.dim_date (date_key),
  CONSTRAINT fk_fact_discharge_facility FOREIGN KEY (facility_key) REFERENCES gold.dim_facility (facility_key),
  CONSTRAINT fk_fact_discharge_patient_profile FOREIGN KEY (patient_profile_key) REFERENCES gold.dim_patient_profile (patient_profile_key),
  CONSTRAINT fk_fact_discharge_admission_type FOREIGN KEY (admission_type_key) REFERENCES gold.dim_admission_type (admission_type_key),
  CONSTRAINT fk_fact_discharge_disposition FOREIGN KEY (disposition_key) REFERENCES gold.dim_disposition (disposition_key),
  CONSTRAINT fk_fact_discharge_diagnosis FOREIGN KEY (diagnosis_key) REFERENCES gold.dim_diagnosis (diagnosis_key),
  CONSTRAINT fk_fact_discharge_procedure FOREIGN KEY (procedure_key) REFERENCES gold.dim_procedure (procedure_key),
  CONSTRAINT fk_fact_discharge_drg FOREIGN KEY (drg_key) REFERENCES gold.dim_drg (drg_key),
  CONSTRAINT fk_fact_discharge_severity FOREIGN KEY (severity_key) REFERENCES gold.dim_severity (severity_key),
  CONSTRAINT fk_fact_discharge_benchmark FOREIGN KEY (benchmark_key) REFERENCES gold.dim_benchmark (benchmark_key),
  CONSTRAINT fk_fact_discharge_payer_1 FOREIGN KEY (payer_1_key) REFERENCES gold.dim_payer (payer_key),
  CONSTRAINT fk_fact_discharge_payer_2 FOREIGN KEY (payer_2_key) REFERENCES gold.dim_payer (payer_key),
  CONSTRAINT fk_fact_discharge_payer_3 FOREIGN KEY (payer_3_key) REFERENCES gold.dim_payer (payer_key)
)
CLUSTER BY (discharge_year);

CREATE TABLE IF NOT EXISTS gold.report_ai_driver (
  discharge_year INT,
  driver_level INT,
  driver_name STRING,
  previous_total_costs DOUBLE,
  total_costs DOUBLE,
  costs_change DOUBLE,
  costs_growth_rate DOUBLE
);

CREATE TABLE IF NOT EXISTS gold.report_ai_summary (
  page_name STRING,
  summary STRING,
  created_at TIMESTAMP
);

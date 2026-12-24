USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE TABLE gold.report_patient_group AS
WITH patient AS (
  SELECT
    discharge_year,
    hospital_service_area,
    hospital_county,
    permanent_facility_id,
    facility_name,
    age_group,
    gender,
    race,
    payer_group_1,
    count(1) AS discharge_count,
    sum(length_of_stay) AS patient_day_count,
    sum(region_expected_length_of_stay) AS expected_patient_day_count,
    count_if(is_expired) AS death_count,
    sum(region_expected_mortality) AS expected_death_count,
    count_if(is_emergency_department) AS emergency_department_count,
    count_if(disposition_group = 'Left Against Medical Advice') AS left_against_medical_advice_count,
    count(birth_weight) AS weighed_newborn_count,
    count_if(birth_weight < 2500) AS low_birth_weight_count
  FROM gold.view_discharge
  GROUP BY ALL
),
grouped AS (
  SELECT
    * EXCEPT (age_group, gender, race, payer_group_1),
    stack(4,
      'Age', age_group,
      'Gender', gender,
      'Race', race,
      'Payer', payer_group_1
    ) AS (group_type, group_name)
  FROM patient
)
SELECT
  discharge_year,
  hospital_service_area,
  hospital_county,
  permanent_facility_id,
  facility_name,
  group_type,
  group_name,
  sum(discharge_count) AS discharge_count,
  sum(patient_day_count) AS patient_day_count,
  sum(expected_patient_day_count) AS expected_patient_day_count,
  sum(death_count) AS death_count,
  sum(expected_death_count) AS expected_death_count,
  sum(emergency_department_count) AS emergency_department_count,
  sum(left_against_medical_advice_count) AS left_against_medical_advice_count,
  sum(weighed_newborn_count) AS weighed_newborn_count,
  sum(low_birth_weight_count) AS low_birth_weight_count
FROM grouped
GROUP BY ALL;

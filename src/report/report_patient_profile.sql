USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE VIEW gold.report_patient_profile AS
SELECT
  discharge_year,
  age_group,
  gender,
  race,
  ethnicity,
  measure(discharge_count) AS discharge_count,
  measure(patient_day_count) AS patient_day_count,
  measure(average_length_of_stay) AS average_length_of_stay,
  measure(total_charges) AS total_charges,
  measure(total_costs) AS total_costs,
  measure(average_charges) AS average_charges,
  measure(average_costs) AS average_costs,
  measure(average_costs_per_day) AS average_costs_per_day,
  measure(charge_to_cost_ratio) AS charge_to_cost_ratio,
  measure(mortality_rate) AS mortality_rate,
  measure(severe_rate) AS severe_rate,
  measure(emergency_department_rate) AS emergency_department_rate,
  measure(surgical_rate) AS surgical_rate,
  measure(home_discharge_rate) AS home_discharge_rate,
  measure(left_against_medical_advice_rate) AS left_against_medical_advice_rate
FROM gold.metric_discharge
GROUP BY ALL;

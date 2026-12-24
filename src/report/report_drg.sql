USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE VIEW gold.report_drg AS
SELECT
  discharge_year,
  apr_mdc_code,
  apr_mdc_description,
  apr_drg_code,
  apr_drg_description,
  apr_medical_surgical,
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
  measure(severe_rate) AS severe_rate
FROM gold.metric_discharge
GROUP BY ALL;

USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE VIEW gold.report_county AS
SELECT
  discharge_year,
  hospital_service_area,
  hospital_county,
  measure(discharge_count) AS discharge_count,
  measure(facility_count) AS facility_count,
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
  measure(surgical_rate) AS surgical_rate
FROM gold.metric_discharge
GROUP BY ALL;

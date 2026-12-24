USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE TABLE gold.report_facility AS
WITH facility AS (
  SELECT
    discharge_year,
    hospital_service_area,
    hospital_county,
    permanent_facility_id,
    facility_name,
    is_costs_reliable,
    sum(discharge_count) AS discharge_count,
    sum(patient_day_count) AS patient_day_count,
    sum(total_charges) AS total_charges,
    sum(total_costs) AS total_costs,
    sum(death_count) AS death_count,
    sum(expected_death_count) AS expected_death_count,
    try_divide(sum(total_costs), sum(discharge_count)) AS average_costs,
    try_divide(sum(patient_day_count), sum(discharge_count)) AS average_length_of_stay,
    try_divide(sum(death_count), sum(discharge_count)) AS mortality_rate,
    try_divide(sum(total_charges), sum(total_costs)) AS charge_to_cost_ratio,
    try_divide(sum(total_costs), sum(expected_costs)) AS costs_index,
    try_divide(sum(patient_day_count), sum(expected_patient_day_count)) AS length_of_stay_index,
    try_divide(sum(death_count), sum(expected_death_count)) AS mortality_index,
    sum(costs_gap) AS costs_gap,
    sum(bed_gap_count) AS bed_gap_count,
    max_by(service_line, costs_gap) AS largest_gap_service_line
  FROM gold.report_service_line
  WHERE permanent_facility_id <> 'Redacted for Confidentiality'
  GROUP BY ALL
),
compared AS (
  SELECT
    *,
    try_divide(average_costs, lag(average_costs) OVER (PARTITION BY permanent_facility_id, hospital_county ORDER BY discharge_year)) - 1 AS average_costs_growth_rate,
    rank() OVER (PARTITION BY discharge_year ORDER BY costs_gap DESC) AS costs_gap_rank,
    discharge_count >= 1000
      AND mortality_index >= 1.25
      AND death_count - expected_death_count > 3 * sqrt(expected_death_count) AS is_mortality_high
  FROM facility
)
SELECT
  *,
  count_if(is_mortality_high) OVER (PARTITION BY permanent_facility_id, hospital_county) AS mortality_high_year_count,
  CASE
    WHEN discharge_count < 1000 THEN 'Too small to judge'
    WHEN NOT is_costs_reliable THEN 'Check cost data'
    WHEN costs_index > 1.05 AND length_of_stay_index > 1.05 THEN 'Shorten stays'
    WHEN costs_index > 1.05 THEN 'Lower cost per day'
    WHEN length_of_stay_index > 1.05 THEN 'Free up beds'
    ELSE 'On track'
  END AS focus_area
FROM compared;

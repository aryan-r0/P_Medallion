USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE TABLE gold.report_service_line AS
WITH service_line AS (
  SELECT
    discharge_year,
    hospital_service_area,
    hospital_county,
    permanent_facility_id,
    facility_name,
    service_line,
    count(1) AS discharge_count,
    sum(length_of_stay) AS patient_day_count,
    sum(region_expected_length_of_stay) AS expected_patient_day_count,
    sum(total_charges) AS total_charges,
    sum(total_costs) AS total_costs,
    sum(region_expected_costs) AS expected_costs,
    sum(state_expected_costs) AS state_expected_costs,
    count_if(is_expired) AS death_count,
    sum(region_expected_mortality) AS expected_death_count,
    count_if(disposition_group = 'Left Against Medical Advice') AS left_against_medical_advice_count
  FROM gold.view_discharge
  GROUP BY ALL
),
checked AS (
  SELECT
    *,
    sum(total_charges) OVER facility >= sum(total_costs) OVER facility AS is_costs_reliable
  FROM service_line
  WINDOW facility AS (PARTITION BY discharge_year, permanent_facility_id, hospital_county)
)
SELECT
  *,
  CASE WHEN is_costs_reliable THEN greatest(total_costs - expected_costs, 0) ELSE 0 END AS costs_gap,
  greatest(patient_day_count - expected_patient_day_count, 0) / 365 AS bed_gap_count
FROM checked;

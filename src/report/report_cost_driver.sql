USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE TABLE gold.report_cost_driver AS
WITH yearly AS (
  SELECT
    discharge_year,
    hospital_service_area,
    hospital_county,
    permanent_facility_id,
    facility_name,
    apr_drg_code,
    count(1) AS discharge_count,
    sum(length_of_stay) AS patient_day_count,
    CAST(sum(total_costs) AS DOUBLE) AS total_costs
  FROM gold.view_discharge
  GROUP BY ALL
),
previous AS (
  SELECT
    * EXCEPT (discharge_year, discharge_count, patient_day_count, total_costs),
    discharge_year + 1 AS discharge_year,
    discharge_count AS previous_discharge_count,
    patient_day_count / discharge_count AS previous_length_of_stay,
    total_costs AS previous_total_costs,
    total_costs / patient_day_count AS previous_costs_per_day
  FROM yearly
  WHERE discharge_year < (SELECT max(discharge_year) FROM yearly)
),
compared AS (
  SELECT
    *,
    discharge_count * coalesce(previous_length_of_stay * previous_costs_per_day, total_costs / discharge_count) AS costs_at_previous_rate,
    discharge_count * previous_length_of_stay * previous_costs_per_day AS costs_at_previous_stay,
    patient_day_count * previous_costs_per_day AS costs_at_previous_price
  FROM yearly
  FULL JOIN previous USING (discharge_year, hospital_service_area, hospital_county, permanent_facility_id, facility_name, apr_drg_code)
  WHERE discharge_year > (SELECT min(discharge_year) FROM yearly)
),
facility AS (
  SELECT
    discharge_year,
    hospital_service_area,
    hospital_county,
    permanent_facility_id,
    facility_name,
    coalesce(sum(total_costs), 0) AS total_costs,
    coalesce(sum(previous_total_costs), 0) AS previous_total_costs,
    coalesce(sum(costs_at_previous_rate), 0) AS costs_at_previous_rate,
    coalesce(sum(discharge_count) * sum(previous_total_costs) / sum(previous_discharge_count), sum(total_costs), 0) AS costs_at_previous_average,
    coalesce(sum(costs_at_previous_price - costs_at_previous_stay), 0) AS length_of_stay_change,
    coalesce(sum(total_costs - costs_at_previous_price), 0) AS price_change
  FROM compared
  GROUP BY ALL
)
SELECT
  discharge_year,
  hospital_service_area,
  hospital_county,
  permanent_facility_id,
  facility_name,
  stack(4,
    'Number of stays', costs_at_previous_average - previous_total_costs,
    'Type of cases', costs_at_previous_rate - costs_at_previous_average,
    'Length of stay', length_of_stay_change,
    'Cost per day', price_change
  ) AS (cost_driver, costs_change)
FROM facility;

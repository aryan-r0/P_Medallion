USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE TABLE gold.report_action AS
WITH latest AS (
  SELECT
    max(discharge_year) AS discharge_year,
    count(DISTINCT discharge_year) AS year_count
  FROM gold.report_scorecard
),
facility AS (
  SELECT
    sum(costs_gap) AS costs_gap,
    sum(bed_gap_count) AS bed_gap_count,
    count_if(costs_gap_before < total_costs_gap / 2) AS half_gap_facility_count,
    count_if(mortality_high_year_count = year_count) AS mortality_facility_count
  FROM (
    SELECT
      *,
      sum(costs_gap) OVER () AS total_costs_gap,
      sum(costs_gap) OVER (ORDER BY costs_gap DESC, permanent_facility_id) - costs_gap AS costs_gap_before
    FROM gold.report_facility
    JOIN latest USING (discharge_year)
  )
),
cost_driver AS (
  SELECT
    max_by(cost_driver, abs(costs_change)) AS cost_driver,
    max_by(costs_change, abs(costs_change)) AS costs_change,
    sum(costs_change) AS total_costs_change
  FROM (
    SELECT
      cost_driver,
      sum(costs_change) AS costs_change
    FROM gold.report_cost_driver
    JOIN latest USING (discharge_year)
    GROUP BY cost_driver
  )
),
high_cost AS (
  SELECT
    sum(total_costs) FILTER (WHERE costs_group = 'Top 1%') AS total_costs,
    sum(total_costs) FILTER (WHERE costs_group = 'Top 1%') / sum(total_costs) AS costs_share_rate
  FROM gold.report_high_cost
  JOIN latest USING (discharge_year)
),
service_line AS (
  SELECT
    max_by(service_line, costs_gap) AS costs_service_line,
    max(costs_gap) AS costs_gap,
    max_by(service_line, bed_gap_count) AS bed_service_line,
    max_by(service_line, left_rate) AS left_service_line,
    max(left_rate) AS left_rate,
    max_by(left_count, left_rate) AS left_count
  FROM (
    SELECT
      service_line,
      sum(costs_gap) AS costs_gap,
      sum(bed_gap_count) AS bed_gap_count,
      sum(left_against_medical_advice_count) AS left_count,
      try_divide(sum(left_against_medical_advice_count), sum(discharge_count)) AS left_rate
    FROM gold.report_service_line
    JOIN latest USING (discharge_year)
    GROUP BY service_line
  )
),
diagnosis AS (
  SELECT
    max_by(ccsr_diagnosis_description, death_count) AS diagnosis_name,
    max(death_count) AS death_count,
    max(death_share_rate) AS death_share_rate
  FROM gold.report_diagnosis
  JOIN latest USING (discharge_year)
),
quality AS (
  SELECT
    count_if(check_level = 'critical') AS critical_count,
    count_if(check_level = 'critical' AND is_passed) AS critical_passed_count,
    count_if(check_level = 'warning' AND NOT is_passed) AS warning_count
  FROM gold.report_quality
)
SELECT
  1 AS action_order,
  'CEO' AS action_owner,
  'Hospitals above their regional average for the same cases' AS finding,
  concat('Start with ', half_gap_facility_count, ' hospitals. They hold half of the gap') AS next_step,
  concat('$', format_number(costs_gap / 1e9, 1), ' billion') AS action_size
FROM facility
UNION ALL
SELECT
  2,
  'CFO',
  concat(cost_driver, ' explains ', format_number(100 * costs_change / total_costs_change, 0), '% of the change in costs this year'),
  CASE cost_driver
    WHEN 'Cost per day' THEN 'Review staffing, supply and drug prices first'
    WHEN 'Length of stay' THEN 'Find what delays patients who are ready to leave'
    WHEN 'Type of cases' THEN 'Check that prices follow the harder cases'
    ELSE 'Plan beds and staff for the new number of patients'
  END,
  concat('$', format_number(costs_change / 1e9, 1), ' billion')
FROM cost_driver
UNION ALL
SELECT
  3,
  'CFO',
  concat('1% of stays use ', format_number(100 * costs_share_rate, 0), '% of all costs'),
  'Give every very expensive stay one responsible manager',
  concat('$', format_number(total_costs / 1e9, 1), ' billion')
FROM high_cost
UNION ALL
SELECT
  4,
  'COO',
  'Beds filled by stays longer than the regional average',
  concat('Start with ', lower(bed_service_line), ', the largest source'),
  concat(format_number(bed_gap_count, 0), ' beds')
FROM facility
CROSS JOIN service_line
UNION ALL
SELECT
  5,
  'COO',
  concat(costs_service_line, ': the largest cost gap of all services'),
  'Compare how the best and the worst hospitals treat the same case',
  concat('$', format_number(costs_gap / 1e6, 0), ' million')
FROM service_line
UNION ALL
SELECT
  6,
  'CMO',
  concat(initcap(diagnosis_name), ' causes ', format_number(100 * death_share_rate, 0), '% of deaths in hospital'),
  'Put early detection of this diagnosis first',
  concat(format_number(death_count, 0), ' deaths')
FROM diagnosis
UNION ALL
SELECT
  7,
  'CMO',
  'Hospitals with far more deaths than expected in every year',
  'Review their cases. Some may treat mainly dying patients',
  concat(mortality_facility_count, ' hospitals')
FROM facility
UNION ALL
SELECT
  8,
  'CMO',
  concat(left_service_line, ': ', format_number(100 * left_rate, 0), '% of patients leave against advice'),
  'Offer treatment for the cause during the stay',
  concat(format_number(left_count, 0), ' stays')
FROM service_line
UNION ALL
SELECT
  9,
  'CTO',
  concat(critical_passed_count, ' of ', critical_count, ' critical data checks passed'),
  'Read the warnings on the Data trust page',
  concat(warning_count, ' warnings')
FROM quality;

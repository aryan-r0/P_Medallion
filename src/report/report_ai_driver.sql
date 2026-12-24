USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.report_ai_driver BY NAME
WITH latest AS (
  SELECT max(discharge_year) AS latest_year
  FROM gold.report_scorecard
),
discharge AS (
  SELECT
    hospital_service_area AS region,
    service_line AS service,
    payer_group_1 AS payer,
    age_group AS age,
    apr_severity_of_illness AS severity,
    discharge_year = latest_year AS is_latest_year,
    CAST(sum(total_costs) AS DOUBLE) AS total_costs
  FROM gold.view_discharge
  JOIN latest ON discharge_year >= latest_year - 1
  GROUP BY ALL
)
SELECT
  latest_year AS discharge_year,
  size(contributor) AS driver_level,
  replace(array_join(transform(contributor, item -> concat(upper(left(item, 1)), substr(item, 2))), ' and '), '=', ': ') AS driver_name,
  metric_control AS previous_total_costs,
  metric_test AS total_costs,
  change AS costs_change,
  relative_change AS costs_growth_rate
FROM ai_top_drivers(
  input => TABLE(discharge),
  metric => 'total_costs',
  is_test => 'is_latest_year',
  dimensions => ARRAY('region', 'service', 'payer', 'age', 'severity'),
  aggregation => 'sum',
  min_support => 0.01
)
CROSS JOIN latest
WHERE contributor[0] <> 'all';

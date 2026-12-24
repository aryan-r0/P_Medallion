USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.dim_date BY NAME
SELECT
  CAST(date_format(calendar_date, 'yyyyMMdd') AS INT) AS date_key,
  calendar_date,
  year(calendar_date) AS calendar_year,
  quarter(calendar_date) AS calendar_quarter,
  month(calendar_date) AS calendar_month,
  date_format(calendar_date, 'MMMM') AS month_name,
  weekday(calendar_date) + 1 AS day_of_week,
  date_format(calendar_date, 'EEEE') AS day_name,
  weekday(calendar_date) >= 5 AS is_weekend
FROM (
  SELECT explode(sequence(
    trunc(min(admission_date), 'YEAR'),
    last_day(add_months(trunc(max(discharge_date), 'YEAR'), 11))
  )) AS calendar_date
  FROM silver.clean_discharge
);

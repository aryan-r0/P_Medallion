USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE VIEW gold.report_load AS
WITH source_year AS (
  SELECT
    source_dataset_id,
    max(discharge_year) AS discharge_year
  FROM silver.clean_discharge
  GROUP BY source_dataset_id
)
SELECT
  source_dataset_id,
  discharge_year,
  load_id,
  load_type,
  landed_row_count,
  source_row_count,
  source_updated_at,
  loaded_at
FROM audit.log_load
LEFT JOIN source_year USING (source_dataset_id);

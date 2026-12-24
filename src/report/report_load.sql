USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE VIEW gold.report_load AS
SELECT
  source_dataset_id,
  load_id,
  load_type,
  landed_row_count,
  source_row_count,
  source_updated_at,
  loaded_at
FROM audit.log_load;

USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE VIEW gold.report_quality AS
SELECT
  table_name,
  check_level,
  check_name,
  failed_row_count,
  is_passed,
  checked_at
FROM audit.log_quality
WHERE checked_at IN (SELECT max(checked_at) FROM audit.log_quality GROUP BY table_name);

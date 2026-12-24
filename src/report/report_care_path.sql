USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE TABLE gold.report_care_path AS
SELECT
  discharge_year,
  hospital_service_area,
  hospital_county,
  permanent_facility_id,
  facility_name,
  CASE
    WHEN payer_group_1 IN ('Medicare', 'Medicaid', 'Commercial') THEN payer_group_1
    ELSE 'Other payer'
  END AS payer_group,
  CASE
    WHEN service_line IN ('Pregnancy and childbirth', 'Newborns') THEN 'Births'
    WHEN service_line IN ('Mental health', 'Alcohol and drug use') THEN 'Mental health and addiction'
    WHEN is_surgical THEN 'Surgery'
    ELSE 'Medical care'
  END AS care_type,
  CASE disposition_group
    WHEN 'Home' THEN 'Home'
    WHEN 'Home Health' THEN 'Home with nursing'
    WHEN 'Post-Acute Facility' THEN 'Nursing home or rehab'
    WHEN 'Hospital Transfer' THEN 'Another hospital'
    WHEN 'Hospice' THEN 'Hospice or died'
    WHEN 'Expired' THEN 'Hospice or died'
    ELSE 'Left early or other'
  END AS care_outcome,
  count(1) AS discharge_count,
  sum(length_of_stay) AS patient_day_count,
  sum(total_costs) AS total_costs
FROM gold.view_discharge
GROUP BY ALL;

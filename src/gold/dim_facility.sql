USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.dim_facility BY NAME
SELECT DISTINCT
  xxhash64(permanent_facility_id, operating_certificate_number, hospital_county) AS facility_key,
  permanent_facility_id,
  max_by(facility_name, discharge_year) OVER (PARTITION BY permanent_facility_id) AS facility_name,
  operating_certificate_number,
  hospital_county,
  hospital_service_area
FROM (
  SELECT DISTINCT
    discharge_year,
    permanent_facility_id,
    facility_name,
    operating_certificate_number,
    hospital_county,
    hospital_service_area
  FROM silver.clean_discharge
  WHERE NOT is_deleted
);

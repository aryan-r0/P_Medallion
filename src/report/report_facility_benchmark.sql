USE CATALOG IDENTIFIER(:catalog);

CREATE OR REPLACE VIEW gold.report_facility_benchmark AS
WITH peer AS (
  SELECT
    discharge_year,
    drg_key,
    severity_key,
    avg(length_of_stay) AS expected_length_of_stay,
    avg(total_costs) AS expected_costs,
    avg(CAST(disposition.is_expired AS INT)) AS expected_mortality
  FROM gold.fact_discharge AS fact
  JOIN gold.dim_disposition AS disposition ON fact.disposition_key = disposition.disposition_key
  GROUP BY ALL
)
SELECT
  fact.discharge_year,
  facility.hospital_service_area,
  facility.hospital_county,
  facility.permanent_facility_id,
  facility.facility_name,
  count(1) AS discharge_count,
  avg(fact.length_of_stay) AS average_length_of_stay,
  avg(peer.expected_length_of_stay) AS expected_length_of_stay,
  try_divide(sum(fact.length_of_stay), sum(peer.expected_length_of_stay)) AS length_of_stay_index,
  avg(fact.total_costs) AS average_costs,
  avg(peer.expected_costs) AS expected_costs,
  try_divide(sum(fact.total_costs), sum(peer.expected_costs)) AS costs_index,
  avg(CAST(disposition.is_expired AS INT)) AS mortality_rate,
  avg(peer.expected_mortality) AS expected_mortality_rate,
  try_divide(sum(CAST(disposition.is_expired AS INT)), sum(peer.expected_mortality)) AS mortality_index
FROM gold.fact_discharge AS fact
JOIN peer
  ON fact.discharge_year = peer.discharge_year
  AND fact.drg_key = peer.drg_key
  AND fact.severity_key = peer.severity_key
JOIN gold.dim_facility AS facility ON fact.facility_key = facility.facility_key
JOIN gold.dim_disposition AS disposition ON fact.disposition_key = disposition.disposition_key
WHERE facility.permanent_facility_id <> 'Redacted for Confidentiality'
GROUP BY ALL;

USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.dim_disposition BY NAME
SELECT DISTINCT
  xxhash64(patient_disposition) AS disposition_key,
  patient_disposition,
  CASE
    WHEN patient_disposition = 'Home or Self Care' THEN 'Home'
    WHEN patient_disposition = 'Home w/ Home Health Services' THEN 'Home Health'
    WHEN patient_disposition LIKE 'Hospice%' THEN 'Hospice'
    WHEN patient_disposition = 'Expired' THEN 'Expired'
    WHEN patient_disposition = 'Left Against Medical Advice' THEN 'Left Against Medical Advice'
    WHEN patient_disposition IN (
      'Skilled Nursing Home',
      'Inpatient Rehabilitation Facility',
      'Medicare Cert Long Term Care Hospital',
      'Medicaid Cert Nursing Facility',
      'Facility w/ Custodial/Supportive Care',
      'Hosp Basd Medicare Approved Swing Bed'
    ) THEN 'Post-Acute Facility'
    WHEN patient_disposition IN (
      'Short-term Hospital',
      'Psychiatric Hospital or Unit of Hosp',
      'Cancer Center or Childrens Hospital',
      'Critical Access Hospital',
      'Federal Health Care Facility'
    ) THEN 'Hospital Transfer'
    ELSE 'Other'
  END AS disposition_group,
  patient_disposition = 'Expired' AS is_expired
FROM silver.clean_discharge
WHERE NOT is_deleted;

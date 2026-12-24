USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.dim_payer BY NAME
SELECT DISTINCT
  xxhash64(payment_typology) AS payer_key,
  payment_typology,
  CASE
    WHEN payment_typology IN ('Medicare', 'Medicaid', 'Self-Pay', 'Not Available', 'Not Applicable') THEN payment_typology
    WHEN payment_typology IN ('Private Health Insurance', 'Blue Cross/Blue Shield', 'Managed Care, Unspecified') THEN 'Commercial'
    WHEN payment_typology IN ('Federal/State/Local/VA', 'Department of Corrections') THEN 'Other Government'
    ELSE 'Other'
  END AS payer_group
FROM (
  SELECT explode(array(payment_typology_1, payment_typology_2, payment_typology_3)) AS payment_typology
  FROM silver.clean_discharge
  WHERE NOT is_deleted
);

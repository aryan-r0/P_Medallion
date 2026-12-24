USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.dim_drg BY NAME
SELECT DISTINCT
  xxhash64(apr_drg_code, apr_mdc_code) AS drg_key,
  apr_drg_code,
  max_by(apr_drg_description, discharge_year) OVER (PARTITION BY apr_drg_code) AS apr_drg_description,
  apr_mdc_code,
  max_by(apr_mdc_description, discharge_year) OVER (PARTITION BY apr_mdc_code) AS apr_mdc_description,
  CASE apr_mdc_code
    WHEN '00' THEN 'Transplants'
    WHEN '01' THEN 'Brain and nerves'
    WHEN '02' THEN 'Eyes'
    WHEN '03' THEN 'Ear, nose and throat'
    WHEN '04' THEN 'Lungs and breathing'
    WHEN '05' THEN 'Heart and circulation'
    WHEN '06' THEN 'Digestive system'
    WHEN '07' THEN 'Liver and pancreas'
    WHEN '08' THEN 'Bones and joints'
    WHEN '09' THEN 'Skin and breast'
    WHEN '10' THEN 'Diabetes and metabolism'
    WHEN '11' THEN 'Kidneys and urinary tract'
    WHEN '12' THEN 'Male reproductive system'
    WHEN '13' THEN 'Female reproductive system'
    WHEN '14' THEN 'Pregnancy and childbirth'
    WHEN '15' THEN 'Newborns'
    WHEN '16' THEN 'Blood and immune system'
    WHEN '17' THEN 'Blood cancers and chemotherapy'
    WHEN '18' THEN 'Severe infections'
    WHEN '19' THEN 'Mental health'
    WHEN '20' THEN 'Alcohol and drug use'
    WHEN '21' THEN 'Injuries and poisoning'
    WHEN '22' THEN 'Burns'
    WHEN '23' THEN 'Rehabilitation and aftercare'
    WHEN '24' THEN 'HIV'
    WHEN '25' THEN 'Major trauma'
    ELSE 'Other'
  END AS service_line,
  max_by(apr_medical_surgical, discharge_year) OVER (PARTITION BY apr_drg_code) AS apr_medical_surgical,
  max_by(apr_medical_surgical = 'Surgical', discharge_year) OVER (PARTITION BY apr_drg_code) AS is_surgical
FROM (
  SELECT DISTINCT
    discharge_year,
    apr_drg_code,
    apr_drg_description,
    apr_mdc_code,
    apr_mdc_description,
    apr_medical_surgical
  FROM silver.clean_discharge
  WHERE NOT is_deleted
);

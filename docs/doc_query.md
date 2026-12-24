# Query guide

Use this guide when you want to answer a question that the dashboard does not answer. It says which table to read, which rules keep an answer right, and shows queries you can copy. Every result below comes from the full data of 8,561,184 stays.

Run the queries in the SQL editor of Databricks. If you changed the parameter `catalog`, write your name instead of `sparcs_dev`.

## Which table to read

Start at the top and stop at the first line that fits.

| Your question | Read | Because |
|---|---|---|
| What does a word, a page or a chart mean? | `gold.report_guide` | It explains every word, page, chart and report |
| How does one hospital compare with others? | `gold.report_facility` | One row for each hospital and year, already compared with its region |
| Which service costs too much or blocks beds? | `gold.report_service_line` | One row for each hospital, service and year |
| Why did costs change? | `gold.report_cost_driver` | The change is already split into four reasons |
| Who pays, and where do patients go? | `gold.report_payer`, `gold.report_care_path` | Costs by payer, kind of care and place after the stay |
| Do groups of patients get the same result? | `gold.report_patient_group`, `gold.report_patient_mix` | Counts by age, gender, race, payer and severity |
| Any other count, average or rate | `gold.metric_discharge` | 27 measures that you can group by 32 columns, always with the same formula |
| A median, a distribution or a list of single stays | `gold.view_discharge` | One row for each stay with all labels |
| What was published before we cleaned it? | `bronze.raw_discharge` | The original text of every value |

The full list with the size of every report is in [reports](doc_report.md#the-17-reports). Every column is in the [data dictionary](doc_data_dictionary.md).

## Eleven rules for a right answer

| Rule | Why |
|---|---|
| One row is a stay, not a person | The publisher removed the patients, so one person can have several rows. Write "stays", never "patients treated" |
| Never use `patient_id`, `admission_date` or `discharge_date` for an insight | They are made up. Only the year is real, so readmissions, months and weekdays cannot be answered |
| Wrap every measure of `metric_discharge` in `measure()` | A metric view calculates the formula for the groups you choose. Without `measure()` the query fails |
| Never average an average | Divide the sums. [Query 2](#2-divide-the-sums-never-average-the-averages) shows the difference |
| Say which year you mean | `discharge_year = (SELECT max(discharge_year) FROM ...)` keeps a query right when a new year arrives |
| Leave out `Redacted for Confidentiality` when you rank hospitals, counties or regions | 21,232 stays have no hospital. Keep them in totals of the state |
| Compare hospitals with an index, not with an average | An average is high when the patients are more ill. An index compares the same cases |
| Use `region_` indexes for hospitals and `state_` indexes for regions | A region compared with itself is always 1.00 |
| Leave out `Too small to judge` and `Check cost data` when you rank an index | Few stays or wrong costs make an index jump |
| Costs are not charges | Costs are what the care is estimated to cost. Charges are the bill before discounts. Neither says what was paid |
| Names are stored in upper case, and rates are fractions from 0 to 1 | Use `ILIKE '%strong%'` to find a hospital, and multiply a rate by 100 to show percent |

## Queries

### 1. How many stays, and what did they cost?

```sql
SELECT
  discharge_year,
  measure(discharge_count) AS discharge_count,
  measure(total_costs) AS total_costs,
  measure(average_costs) AS average_costs,
  measure(average_length_of_stay) AS average_length_of_stay,
  measure(mortality_rate) AS mortality_rate
FROM sparcs_dev.gold.metric_discharge
GROUP BY ALL
ORDER BY discharge_year;
```

| `discharge_year` | `discharge_count` | `total_costs` | `average_costs` | `average_length_of_stay` | `mortality_rate` |
|---|---|---|---|---|---|
| 2021 | 2,135,260 | 46,751,757,948 | 21,895 | 5.75 | 0.0304 |
| 2022 | 2,103,433 | 49,276,538,394 | 23,427 | 5.83 | 0.0282 |
| 2023 | 2,125,754 | 53,473,582,089 | 25,155 | 5.78 | 0.0253 |
| 2024 | 2,196,737 | 58,030,287,623 | 26,417 | 5.81 | 0.0248 |

Use these four rows to check your own queries. A total for the state must match them.

### 2. Divide the sums, never average the averages

```sql
SELECT
  sum(total_costs) / sum(discharge_count) AS right_average,
  avg(average_costs) AS wrong_average
FROM sparcs_dev.gold.report_facility
WHERE discharge_year = 2024;
```

| `right_average` | `wrong_average` |
|---|---|
| 26,440 | 21,964 |

The wrong one counts a hospital with 50 stays as much as a hospital with 50,000. The right one is still slightly different from query 1, because `report_facility` leaves out the stays without a hospital.

### 3. Which hospitals have the largest cost gap?

```sql
SELECT
  facility_name,
  hospital_service_area,
  costs_gap,
  costs_index,
  length_of_stay_index,
  focus_area,
  largest_gap_service_line
FROM sparcs_dev.gold.report_facility
WHERE discharge_year = (SELECT max(discharge_year) FROM sparcs_dev.gold.report_facility)
ORDER BY costs_gap DESC
LIMIT 5;
```

| `facility_name` | `hospital_service_area` | `costs_gap` | `costs_index` | `length_of_stay_index` | `focus_area` | `largest_gap_service_line` |
|---|---|---|---|---|---|---|
| NYU LANGONE HOSPITAL-LONG ISLAND | Long Island | 482,024,652 | 1.48 | 0.80 | Lower cost per day | Heart and circulation |
| STONY BROOK UNIVERSITY HOSPITAL | Long Island | 435,766,526 | 1.43 | 1.08 | Shorten stays | Kidneys and urinary tract |
| NYU LANGONE HOSPITALS | New York City | 428,701,242 | 1.20 | 0.77 | Lower cost per day | Newborns |
| NEW YORK-PRESBYTERIAN HOSPITAL - COLUMBIA PRESBYTERIAN CENTER | New York City | 352,302,638 | 1.16 | 0.98 | Lower cost per day | Heart and circulation |
| UNIVERSITY HOSPITAL OF BROOKLYN | New York City | 290,441,167 | 2.41 | 1.28 | Shorten stays | Heart and circulation |

### 4. What is behind the gap of one hospital?

```sql
SELECT
  service_line,
  discharge_count,
  costs_gap,
  total_costs / expected_costs AS costs_index,
  patient_day_count / expected_patient_day_count AS length_of_stay_index
FROM sparcs_dev.gold.report_service_line
WHERE discharge_year = 2024
  AND facility_name = 'STONY BROOK UNIVERSITY HOSPITAL'
ORDER BY costs_gap DESC
LIMIT 5;
```

| `service_line` | `discharge_count` | `costs_gap` | `costs_index` | `length_of_stay_index` |
|---|---|---|---|---|
| Kidneys and urinary tract | 2,058 | 115,740,235 | 2.12 | 1.08 |
| Heart and circulation | 4,378 | 53,830,539 | 1.37 | 1.06 |
| Brain and nerves | 3,431 | 44,389,910 | 1.36 | 1.07 |
| Bones and joints | 3,038 | 41,699,671 | 1.43 | 1.11 |
| Severe infections | 2,429 | 30,217,076 | 1.34 | 1.08 |

A costs index above 1 with a stay index near 1 means that each day is expensive. When both are above 1, patients also stay longer.

### 5. Why did costs change in one region?

```sql
SELECT
  cost_driver,
  sum(costs_change) AS costs_change
FROM sparcs_dev.gold.report_cost_driver
WHERE discharge_year = 2024
  AND hospital_service_area = 'Western NY'
GROUP BY ALL
ORDER BY costs_change DESC;
```

| `cost_driver` | `costs_change` |
|---|---|
| Cost per day | 457,808,253 |
| Number of stays | 60,052,005 |
| Type of cases | 42,716,740 |
| Length of stay | -27,101,092 |

The four rows add up to the whole change in total costs of the region. Remove the region to see the state, or use `facility_name` to see one hospital.

### 6. Compare two groups of patients fairly

```sql
SELECT
  payer_group_1,
  measure(discharge_count) AS discharge_count,
  measure(average_length_of_stay) AS average_length_of_stay,
  measure(region_length_of_stay_index) AS region_length_of_stay_index
FROM sparcs_dev.gold.metric_discharge
WHERE discharge_year = 2024
  AND payer_group_1 IN ('Medicare', 'Medicaid', 'Commercial')
GROUP BY ALL
ORDER BY region_length_of_stay_index DESC;
```

| `payer_group_1` | `discharge_count` | `average_length_of_stay` | `region_length_of_stay_index` |
|---|---|---|---|
| Medicaid | 635,606 | 5.78 | 1.04 |
| Medicare | 929,267 | 6.69 | 1.01 |
| Commercial | 552,312 | 4.44 | 0.94 |

The average says that Medicare patients stay the longest. The index says that Medicaid patients do, once the same diagnosis group, severity and risk are compared.

### 7. What does a typical stay cost?

```sql
SELECT
  hospital_service_area,
  count(1) AS discharge_count,
  avg(total_costs) AS average_costs,
  percentile_approx(total_costs, 0.5) AS median_costs
FROM sparcs_dev.gold.view_discharge
WHERE discharge_year = 2024
  AND ccsr_diagnosis_description = 'SEPTICEMIA'
  AND hospital_service_area <> 'Redacted for Confidentiality'
GROUP BY ALL
ORDER BY median_costs DESC;
```

| `hospital_service_area` | `discharge_count` | `average_costs` | `median_costs` |
|---|---|---|---|
| New York City | 65,466 | 56,719 | 29,620 |
| Long Island | 29,862 | 35,260 | 21,116 |
| Hudson Valley | 20,053 | 32,438 | 19,347 |
| Southern Tier | 2,467 | 23,900 | 15,318 |
| Finger Lakes | 10,802 | 28,593 | 14,261 |
| Western NY | 9,840 | 29,366 | 13,435 |
| Central NY | 11,434 | 24,900 | 13,236 |
| Capital/Adirondacks | 13,507 | 22,450 | 13,150 |

A median needs every single stay, so this query reads `view_discharge` and not the metric view. Half of the stays cost less than the median. The average is higher, because a few stays are very expensive.

### 8. Which procedures cost the most?

```sql
SELECT
  ccsr_procedure_description,
  measure(discharge_count) AS discharge_count,
  measure(total_costs) AS total_costs,
  measure(average_costs) AS average_costs
FROM sparcs_dev.gold.metric_discharge
WHERE discharge_year = 2024
  AND ccsr_procedure_code <> 'Not Applicable'
GROUP BY ALL
ORDER BY total_costs DESC
LIMIT 5;
```

| `ccsr_procedure_description` | `discharge_count` | `total_costs` | `average_costs` |
|---|---|---|---|
| VENOUS AND ARTERIAL CATHETER PLACEMENT | 35,384 | 1,825,712,987 | 51,597 |
| MECHANICAL VENTILATION | 21,261 | 1,774,751,345 | 83,475 |
| NON-INVASIVE VENTILATION | 54,012 | 1,590,150,966 | 29,441 |
| SPINE FUSION | 21,283 | 1,259,633,668 | 59,185 |
| SPONTANEOUS VAGINAL DELIVERY | 115,706 | 1,253,191,772 | 10,831 |

No report covers procedures, but the metric view does. The costs belong to the whole stay with this main procedure, not to the procedure alone.

### 9. Join the star schema yourself

```sql
SELECT
  second_payer.payment_typology AS second_payer,
  count(1) AS discharge_count
FROM sparcs_dev.gold.fact_discharge AS fact
JOIN sparcs_dev.gold.dim_payer AS first_payer ON fact.payer_1_key = first_payer.payer_key
JOIN sparcs_dev.gold.dim_payer AS second_payer ON fact.payer_2_key = second_payer.payer_key
WHERE fact.discharge_year = 2024
  AND first_payer.payment_typology = 'Medicare'
GROUP BY ALL
ORDER BY discharge_count DESC
LIMIT 5;
```

| `second_payer` | `discharge_count` |
|---|---|
| Medicaid | 265,265 |
| Not Applicable | 252,647 |
| Private Health Insurance | 139,420 |
| Medicare | 134,004 |
| Blue Cross/Blue Shield | 98,209 |

`dim_payer` is joined once for every role, with another alias each time. `dim_date` works the same way for admission and discharge. `view_discharge` already holds all these joins, so write them yourself only when you need a column that the view does not have.

### 10. Trace one number back to the source

```sql
SELECT
  clean.discharge_id,
  raw.source_dataset_id,
  raw.source_row_id,
  raw.length_of_stay AS published_length_of_stay,
  clean.length_of_stay,
  raw.total_costs AS published_total_costs,
  clean.total_costs
FROM sparcs_dev.silver.clean_discharge AS clean
JOIN sparcs_dev.bronze.raw_discharge AS raw USING (source_dataset_id, source_row_id)
WHERE clean.discharge_year = 2024
  AND clean.is_length_of_stay_capped
ORDER BY clean.total_costs DESC
LIMIT 3;
```

| `discharge_id` | `source_dataset_id` | `source_row_id` | `published_length_of_stay` | `length_of_stay` | `published_total_costs` | `total_costs` |
|---|---|---|---|---|---|---|
| DIS-2024-ECFB44DA74634B5A | sf4k-39ay | row-73hh.zv9p_gc3v | 120+ | 120 | 6701232.23 | 6,701,232.23 |
| DIS-2024-4A269A6535472847 | sf4k-39ay | row-2r98-ayj6.pgdk | 120+ | 120 | 6001046.06 | 6,001,046.06 |
| DIS-2024-35F04C4475EE6E19 | sf4k-39ay | row-x8ki~2p5n-t2th | 120+ | 120 | 5881099.17 | 5,881,099.17 |

Take a `discharge_id` from any query on `view_discharge` and use it in the `WHERE` line to see what the publisher sent. You need access to silver and bronze for this one.

### 11. Is the data fresh and checked?

```sql
SELECT
  check_level,
  count(1) AS check_count,
  count_if(is_passed) AS passed_count
FROM sparcs_dev.gold.report_quality
GROUP BY ALL
ORDER BY check_level;
```

| `check_level` | `check_count` | `passed_count` |
|---|---|---|
| critical | 41 | 41 |
| warning | 3 | 1 |

`gold.report_load` shows when each year was loaded.

## Which values can I filter on?

These are all values of the columns you will filter on most. Copy them exactly.

| Column | Values |
|---|---|
| `hospital_service_area` | `Capital/Adirondacks`, `Central NY`, `Finger Lakes`, `Hudson Valley`, `Long Island`, `New York City`, `Redacted for Confidentiality`, `Southern Tier`, `Western NY` |
| `service_line` | `Alcohol and drug use`, `Blood and immune system`, `Blood cancers and chemotherapy`, `Bones and joints`, `Brain and nerves`, `Burns`, `Diabetes and metabolism`, `Digestive system`, `Ear, nose and throat`, `Eyes`, `Female reproductive system`, `HIV`, `Heart and circulation`, `Injuries and poisoning`, `Kidneys and urinary tract`, `Liver and pancreas`, `Lungs and breathing`, `Major trauma`, `Male reproductive system`, `Mental health`, `Newborns`, `Pregnancy and childbirth`, `Rehabilitation and aftercare`, `Severe infections`, `Skin and breast`, `Transplants` |
| `payer_group_1` | `Commercial`, `Medicaid`, `Medicare`, `Not Applicable`, `Not Available`, `Other`, `Other Government`, `Self-Pay` |
| `age_group` | `0-17`, `18-29`, `30-49`, `50-69`, `70 or Older` |
| `gender` | `F`, `M`, `U` |
| `race` | `Black/African American`, `Multi-racial`, `Other Race`, `White` |
| `ethnicity` | `Multi-ethnic`, `Not Span/Hispanic`, `Spanish/Hispanic`, `Unknown` |
| `type_of_admission` | `Elective`, `Emergency`, `Newborn`, `Not Available`, `Trauma`, `Urgent` |
| `disposition_group` | `Expired`, `Home`, `Home Health`, `Hospice`, `Hospital Transfer`, `Left Against Medical Advice`, `Other`, `Post-Acute Facility` |
| `apr_severity_of_illness` | `Extreme`, `Major`, `Minor`, `Moderate`, `Undetermined` |
| `apr_risk_of_mortality` | `Extreme`, `Major`, `Minor`, `Moderate`, `Undetermined` |
| `apr_medical_surgical` | `Medical`, `Not Applicable`, `Surgical` |
| `focus_area` in `report_facility` | `Check cost data`, `Free up beds`, `Lower cost per day`, `On track`, `Shorten stays`, `Too small to judge` |

For a column with many values, look the value up first:

```sql
SELECT DISTINCT facility_name
FROM sparcs_dev.gold.dim_facility
WHERE facility_name ILIKE '%presbyterian%'
ORDER BY facility_name;
```

| `facility_name` |
|---|
| NEW YORK-PRESBYTERIAN DAVID H. KOCH CENTER |
| NEW YORK-PRESBYTERIAN HOSPITAL - ALLEN HOSPITAL |
| NEW YORK-PRESBYTERIAN HOSPITAL - COLUMBIA PRESBYTERIAN CENTER |
| NEW YORK-PRESBYTERIAN HOSPITAL - NEW YORK WEILL CORNELL CENTER |
| NEW YORK-PRESBYTERIAN WESTCHESTER |
| NEW YORK-PRESBYTERIAN WESTCHESTER BEHAVIORAL HEALTH CENTER |
| NEW YORK-PRESBYTERIAN/LOWER MANHATTAN HOSPITAL |
| NEWYORK-PRESBYTERIAN BROOKLYN METHODIST HOSPITAL |
| NEWYORK-PRESBYTERIAN/HUDSON VALLEY HOSPITAL |
| NEWYORK-PRESBYTERIAN/QUEENS |

## Ask instead of writing SQL

The Hospital Discharge Assistant writes the query for you and shows it under every answer. Read the SQL before you use the number: check the year, the filter on `Redacted for Confidentiality` and the measure. It is a good way to start a query that you then change yourself.

## When you want to keep a query

| You want to | Do this |
|---|---|
| Use it again | Save it in the SQL editor |
| Put it on the dashboard | Edit the dashboard, open **Data**, add a dataset with the query and draw a widget on it |
| Give everybody the same measure | Add it to `metric_discharge`, see [the example](doc_script.md#example-1-add-a-measure) |
| Refresh it with every run | Make it a report, see [the example](doc_script.md#example-2-add-a-report) |

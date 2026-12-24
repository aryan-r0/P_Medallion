USE CATALOG IDENTIFIER(:catalog);

INSERT OVERWRITE gold.report_ai_summary BY NAME
WITH latest AS (
  SELECT max(discharge_year) AS discharge_year
  FROM gold.report_scorecard
),
fact AS (
  SELECT
    'Summary' AS page_name,
    measure_order AS fact_order,
    concat(
      measure_name,
      CASE measure_unit
        WHEN 'count' THEN concat(' ', format_number(measure_value, 0))
        WHEN 'billion' THEN concat(' $', format_number(measure_value / 1e9, 1), ' billion')
        WHEN 'dollar' THEN concat(' $', format_number(measure_value, 0))
        WHEN 'days' THEN concat(' ', format_number(measure_value, 2), ' days')
        ELSE concat(' ', format_number(100 * measure_value, 2), '%')
      END,
      ', change from last year ', format_number(100 * change_rate, 1), '%, ', measure_status
    ) AS fact
  FROM gold.report_scorecard
  JOIN latest USING (discharge_year)
  UNION ALL
  SELECT
    'Money',
    row_number() OVER (ORDER BY sum(costs_change) DESC),
    concat(cost_driver, ' changed total costs by $', format_number(sum(costs_change) / 1e6, 0), ' million')
  FROM gold.report_cost_driver
  JOIN latest USING (discharge_year)
  GROUP BY cost_driver
  UNION ALL
  SELECT
    'Money',
    10 + row_number() OVER (ORDER BY sum(total_costs) DESC),
    concat(payer_group, ' stays cost $', format_number(sum(total_costs) / 1e9, 1), ' billion')
  FROM gold.report_payer
  JOIN latest USING (discharge_year)
  GROUP BY payer_group
  UNION ALL
  SELECT
    'Hospitals',
    costs_gap_rank,
    concat(facility_name, ' has a cost gap of $', format_number(costs_gap / 1e6, 0), ' million, focus: ', focus_area, ', start with: ', largest_gap_service_line)
  FROM gold.report_facility
  JOIN latest USING (discharge_year)
  WHERE costs_gap_rank <= 5
  UNION ALL
  SELECT
    'Services',
    row_number() OVER (ORDER BY sum(costs_gap) DESC) AS fact_order,
    concat(service_line, ' has a cost gap of $', format_number(sum(costs_gap) / 1e6, 0), ' million and uses ', format_number(sum(bed_gap_count), 0), ' extra beds a day')
  FROM gold.report_service_line
  JOIN latest USING (discharge_year)
  GROUP BY service_line
  QUALIFY fact_order <= 6
  UNION ALL
  SELECT
    'Patients',
    row_number() OVER (ORDER BY group_type, group_name),
    concat(
      group_type, ' ', group_name, ': ',
      format_number(100 * sum(left_against_medical_advice_count) / sum(discharge_count), 1), '% leave against advice, ',
      format_number(100 * sum(emergency_department_count) / sum(discharge_count), 0), '% arrive through the emergency department, stay index ',
      format_number(try_divide(sum(patient_day_count), sum(expected_patient_day_count)), 2)
    )
  FROM gold.report_patient_group
  JOIN latest USING (discharge_year)
  WHERE group_type IN ('Payer', 'Race')
    AND group_name NOT IN ('Other', 'Not Available', 'Unknown')
  GROUP BY group_type, group_name
  UNION ALL
  SELECT
    'Data trust',
    row_number() OVER (ORDER BY check_level, is_passed),
    concat(count(1), ' ', check_level, ' checks ', CASE WHEN is_passed THEN 'passed' ELSE 'need attention' END)
  FROM gold.report_quality
  GROUP BY check_level, is_passed
),
page AS (
  SELECT
    page_name,
    array_join(transform(array_sort(collect_list(struct(fact_order, fact))), item -> item.fact), '. ') AS page_fact
  FROM fact
  GROUP BY page_name
)
SELECT
  page_name,
  ai_gen(concat(
    'You write for busy hospital executives in New York State. ',
    'Write exactly three sentences and put the character | between them. ',
    'Sentence one says what the numbers show. Sentence two says why it matters. Sentence three says what to check next. ',
    'Use plain English and at most 22 words in each sentence. ',
    'Use only the facts below and do not calculate new numbers. ',
    'A cost gap is the amount above the regional average. It shows where to look first and is not a promised saving. ',
    'A stay index of 1 is average. A difference between groups does not prove unequal treatment. ',
    'Facts: ', page_fact
  )) AS summary,
  current_timestamp() AS created_at
FROM page;

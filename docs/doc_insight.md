# Insights

Every number here was computed from the gold layer on all 8,561,184 discharges. Costs and charges are in US dollars of the year and are not adjusted for inflation.

## The state in four lines

| | 2021 | 2022 | 2023 | 2024 | 2021 to 2024 |
|---|---|---|---|---|---|
| Discharges | 2,135,260 | 2,103,433 | 2,125,754 | 2,196,737 | +2.9% |
| Total costs | $46.8 B | $49.3 B | $53.5 B | $58.0 B | +24.1% |
| Average costs per discharge | $21,895 | $23,427 | $25,155 | $26,417 | +20.7% |
| Mortality rate | 3.04% | 2.82% | 2.53% | 2.48% | -0.56 points |
| Average length of stay | 5.75 | 5.83 | 5.78 | 5.81 | +0.06 days |
| Emergency department rate | 62.6% | 63.6% | 62.8% | 62.7% | +0.1 points |

Source: `report_year`.

## 1. Costs grow because each stay costs more, not because there are more stays

Total costs rose 24.1 percent in three years, while discharges rose only 2.9 percent. Stays did not get longer either. What changed is the cost of a day in hospital, from $3,810 to $4,547, which is 19.3 percent more.

What it means: a plan that only shortens stays or reduces admissions works on the smaller part of the growth.

Source: `report_year`.

## 2. A few stays use a large part of the money

| Group in 2024 | Share of stays | Share of the total |
|---|---|---|
| The most expensive 1 percent of stays | 1.0% | 14.9% of costs |
| The most expensive 5 percent of stays | 5.0% | 32.9% of costs |
| Stays of 30 days or more | 2.0% | 17.7% of patient days and 17.1% of costs |

The median stay cost $14,110, a little over half of the average of $26,417. An average is pulled up by a small number of very expensive stays, so it does not describe a typical patient.

Source: `view_discharge`, `long_stay_rate`.

## 3. Septicemia is the largest single problem

| | 2021 | 2024 |
|---|---|---|
| Discharges | 140,868 | 163,590 |
| Mortality rate | 14.9% | 11.1% |
| Average length of stay | 9.7 days | 9.0 days |
| Total costs | $5.1 B | $6.7 B |

In 2024 septicemia was 7.4 percent of discharges, 11.5 percent of all costs and 33.3 percent of all deaths in hospital. Cases rose 16.1 percent while the mortality rate fell by a quarter.

What it means: septicemia is the first place to look, both for costs and for survival.

Source: `report_diagnosis`.

## 4. The fall in deaths is mostly the end of the COVID-19 wave

COVID-19 discharges fell from 83,574 to 18,290, and the mortality rate of those stays from 10.6 to 3.0 percent. Deaths in hospital fell by 10,346 a year, and about 81 percent of that fall is COVID-19.

Other respiratory illness came back at the same time. Pneumonia rose 59 percent, respiratory failure 36 percent, and influenza went from 449 to 7,213 discharges.

What it means: 2021 is an unusual base year. Compare against 2022 or 2023 as well before calling something a trend.

Source: `report_diagnosis`.

## 5. The same patient costs twice as much in New York City as in the Capital region

| Region in 2024 | Average costs | Costs index | Length of stay index |
|---|---|---|---|
| New York City | $32,654 | 1.20 | 1.04 |
| Long Island | $25,071 | 0.97 | 0.93 |
| Hudson Valley | $23,234 | 0.96 | 1.00 |
| Western NY | $20,045 | 0.77 | 1.00 |
| Finger Lakes | $18,976 | 0.70 | 1.08 |
| Central NY | $18,027 | 0.73 | 0.95 |
| Southern Tier | $16,956 | 0.63 | 0.95 |
| Capital/Adirondacks | $15,777 | 0.59 | 0.91 |

The index compares patients with the same DRG, severity and risk of mortality, so the gap is not explained by sicker patients. Stays are also not much longer. Wages, rents and the way hospitals allocate costs are likely reasons, but the files cannot show which.

New York City has 45.3 percent of discharges and 56.1 percent of costs.

Source: `report_facility_benchmark`, `report_county`.

## 6. Hospitals differ by almost three times, and the difference lasts

Among the 169 hospitals with 1,000 or more discharges in 2024, the costs index is 0.48 at the tenth percentile, 0.84 at the median and 1.40 at the ninetieth. A hospital that was expensive in 2021 was usually still expensive in 2024 (correlation 0.80).

A higher costs index does not go together with a lower or higher mortality index (correlation -0.03).

What it means: the gap is structural and not a matter of one bad year, and spending more does not show up as fewer deaths in hospital. This is a comparison between hospitals and does not prove a cause.

Source: `report_facility_benchmark`.

## 7. Patients are getting older, and Medicare pays for more of them

Discharges of people aged 70 or older rose 12.2 percent, while all other ages together fell 1.0 percent. The oldest group is now 32.2 percent of discharges and 36.0 percent of costs. Medicare went from 39.4 to 42.3 percent of discharges.

More patients also need care after the hospital. The share that goes to a nursing home, rehabilitation or another post-acute facility rose from 10.7 to 11.9 percent.

Source: `report_patient_profile`, `report_payer`.

## 8. Leaving against medical advice follows insurance and addiction

| Group in 2024 | Left against medical advice |
|---|---|
| Opioid-related disorders | 25.4% |
| Alcohol-related disorders | 18.0% |
| Self-Pay | 6.5% |
| Medicaid | 4.7% |
| Medicare | 1.8% |
| Commercial | 1.4% |
| All discharges | 2.6% |

57,701 stays ended this way in 2024. Alcohol-related disorders alone are 7,156 of them, more than any other diagnosis.

Together with opioid-related disorders that is 16 percent of all stays that end this way.

What it means: support for addiction during the stay is a good place to start.

Source: `report_diagnosis`, `report_payer`.

## 9. Outcomes differ by race

| 2024 | Emergency department rate | Left against medical advice | Average length of stay | Low birth weight rate |
|---|---|---|---|---|
| Black/African American | 70.2% | 4.7% | 6.9 days | 14.1% |
| White | 63.1% | 2.0% | 5.6 days | 6.6% |
| Other Race | 57.5% | 2.5% | 5.5 days | 9.4% |
| Multi-racial | 56.2% | 3.2% | 5.7 days | 9.7% |

A Black newborn is more than twice as likely to weigh under 2,500 grams as a White newborn. Low birth weight across the state rose slowly every year, from 8.3 to 8.7 percent.

These are raw rates. They are not adjusted for age, income, region or insurance, and `Other Race` includes Asian and Native American patients.

Source: `report_patient_profile`, `metric_discharge`.

## 10. Bills grow faster than costs

The average charge rose 24.4 percent, from $72,835 to $90,625, against 20.7 percent for costs. Hospitals now bill $3.43 for each dollar of cost. The ratio is 4.29 on Long Island and 4.13 in the Hudson Valley, and only 2.15 in Western NY.

What it means: never use charges to compare what care costs. Two regions with equal costs can bill very different amounts.

Source: `report_year`, `report_county`.

## Read these with care

| Observation | Why it matters |
|---|---|
| Severity `Extreme` fell from 11.1 to 8.3 percent of discharges, while `Major` rose from 22.4 to 26.1 percent. Mortality inside the extreme risk group went up at the same time | This looks like a change in how severity is assigned, not a change in patients. The files do not say so. Compare severity inside one year. The hospital indexes already do |
| Ethnicity `Unknown` rose from 9.6 to 13.2 percent | A falling share in another ethnicity group can simply be missing answers |
| Osteoarthritis stays fell 19.1 percent | Joint replacement often moves to outpatient surgery, which these files do not include. Fewer stays does not mean fewer patients |
| `Expired` counts deaths in the hospital only | A hospital that moves dying patients to a hospice has a lower rate |
| Costs are estimated by the publisher | They come from charges and hospital cost reports, so they follow the way each hospital does its accounting |
| Dates and patients are synthetic | Nothing here says anything about months, seasons or readmissions |

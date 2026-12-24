# Executive briefing

What 8,561,184 hospital stays in New York say, and what to do about it. Written for the CEO, CFO, COO, CMO and CTO. The latest year is 2024.

## In one minute

1. Hospital care cost $58.0 billion in 2024. That is $4.6 billion more than the year before and $11.3 billion more than in 2021.
2. Over three years the main reason is the price of a day in hospital. In 2024 the main reason is more patients.
3. For the same cases, some hospitals cost far more than their neighbours. The gap is $5.7 billion, and nine hospitals hold half of it.
4. Stays that are longer than the regional average fill 2,324 beds every day.
5. Septicemia causes one in three deaths in hospital, and it is still growing.

## What needs a decision

This is `report_action`, the first table on the dashboard. It updates itself after every load.

| Owner | What we found | Next step | Size |
|---|---|---|---|
| CEO | Hospitals above their regional average for the same cases | Start with 9 hospitals. They hold half of the gap | $5.7 billion |
| CFO | Number of stays explains 43% of the change in costs this year | Plan beds and staff for the new number of patients | $2.0 billion |
| CFO | 1% of stays use 15% of all costs | Give every very expensive stay one responsible manager | $8.6 billion |
| COO | Beds filled by stays longer than the regional average | Start with mental health, the largest source | 2,324 beds |
| COO | Severe infections: the largest cost gap of all services | Compare how the best and the worst hospitals treat the same case | $884 million |
| CMO | Septicemia causes 33% of deaths in hospital | Put early detection of this diagnosis first | 18,138 deaths |
| CMO | Hospitals with far more deaths than expected in every year | Review their cases. Some may treat mainly dying patients | 11 hospitals |
| CMO | Alcohol and drug use: 19% of patients leave against advice | Offer treatment for the cause during the stay | 10,470 stays |
| CTO | 41 of 41 critical data checks passed | Read the warnings on the Data Quality Overview page | 2 warnings |

The sizes overlap, so do not add them up. The cost gap shows where to look first. It is not a promised saving, because some hospitals cost more for good reasons, such as teaching, research and rare treatments.

## How the state is doing

| | 2021 | 2022 | 2023 | 2024 | Last year |
|---|---|---|---|---|---|
| Discharges | 2,135,260 | 2,103,433 | 2,125,754 | 2,196,737 | +3.3% |
| Total costs | $46.8 B | $49.3 B | $53.5 B | $58.0 B | +8.5% |
| Costs per discharge | $21,895 | $23,427 | $25,155 | $26,417 | +5.0%, worse |
| Costs per patient day | $3,810 | $4,018 | $4,352 | $4,547 | +4.5%, worse |
| Average length of stay | 5.75 days | 5.83 days | 5.78 days | 5.81 days | Stable |
| Deaths in hospital | 3.04% | 2.82% | 2.53% | 2.48% | Better |
| Stays of 30 days or more | 1.94% | 2.06% | 1.97% | 1.99% | Stable |
| Left against advice | 2.71% | 2.81% | 2.75% | 2.63% | Better |

Report: `report_scorecard`. Dashboard page: Executive Overview.

## For the CFO

### 1. The reason for higher costs has changed

| Reason, in millions of dollars | 2022 | 2023 | 2024 | Three years |
|---|---|---|---|---|
| Cost per day | +2,178 | +3,277 | +1,727 | +7,182 |
| Number of stays | -379 | +239 | +1,978 | +1,838 |
| Length of stay | +1,126 | +247 | +214 | +1,587 |
| Type of cases | -401 | +433 | +637 | +669 |
| Change in total costs | +2,525 | +4,197 | +4,557 | +11,279 |

Cost per day explains 64 percent of the growth over three years. In 2024 it slowed down, and more patients became the largest reason.

**What to do.** Keep the price of a day under control through staffing, supplies and drugs, and plan capacity for more patients. A plan that only works on one of them misses the other half.

Report: `report_cost_driver`. Dashboard page: Financial Overview.

### 2. One stay in a hundred uses 15 percent of the money

| Stays in 2024, most expensive first | Costs | Share of costs |
|---|---|---|
| Top 1% | $8.6 B | 14.9% |
| Next 4% | $10.4 B | 18.0% |
| Next 15% | $16.5 B | 28.4% |
| Other 80% | $22.5 B | 38.7% |

**What to do.** About 22,000 stays make up the top 1 percent. That is few enough to follow one by one, from the first week of the stay.

Report: `report_high_cost`. Dashboard page: Financial Overview.

### 3. Medicare carries the growth

Medicare stays rose from 841,481 to 929,267 since 2021, which is 10.4 percent. Commercial stays fell 2.6 percent and Medicaid stays 3.1 percent. Medicare and Medicaid now cover three quarters of all costs.

**What to do.** A hospital cannot negotiate the prices of Medicare. Costs have to follow what Medicare pays.

The AI ranking says the same. Of all groups, Medicare patients added the most costs in 2024: $3.0 billion. Stays with major severity added $2.6 billion, New York City $2.1 billion and patients of 70 or older $2.0 billion. These groups overlap, so do not add them up.

Follow the money one step further, and the widest path is Medicare patients who need medical care without surgery. They cost $16.2 billion, more than a quarter of all costs.

Report: `report_payer`, `report_ai_driver`, `report_care_path`. Dashboard page: Financial Overview.

## For the CEO

### 4. Nine hospitals hold half of the cost gap

The cost gap is what a hospital spends above the average of its region for the same diagnosis group, severity and risk of dying.

| Hospital | Cost gap | Costs index | Stay index | Work on | Start with |
|---|---|---|---|---|---|
| NYU Langone Hospital-Long Island | $482 M | 1.48 | 0.80 | Lower cost per day | Heart and circulation |
| Stony Brook University Hospital | $436 M | 1.43 | 1.08 | Shorten stays | Kidneys and urinary tract |
| NYU Langone Hospitals | $429 M | 1.20 | 0.77 | Lower cost per day | Newborns |
| New York-Presbyterian, Columbia | $352 M | 1.16 | 0.98 | Lower cost per day | Heart and circulation |
| University Hospital of Brooklyn | $290 M | 2.41 | 1.28 | Shorten stays | Heart and circulation |
| Westchester Medical Center | $266 M | 1.28 | 1.08 | Shorten stays | Heart and circulation |
| Kings County Hospital Center | $223 M | 1.37 | 1.29 | Shorten stays | Severe infections |
| New York-Presbyterian, Weill Cornell | $212 M | 1.14 | 0.96 | Lower cost per day | Heart and circulation |
| NYU Langone Hospital-Brooklyn | $190 M | 1.21 | 0.76 | Lower cost per day | Newborns |

An index of 1.48 means 48 percent above the regional average. There are two kinds of hospitals here. Some keep patients too long. Others already have short stays, but each day is expensive. They need different plans, and `focus_area` says which one fits.

The difference lasts. Of the 70 larger hospitals that were more than 5 percent above their region in at least one year, 35 were above it in all four years. Hospitals that cost more do not have fewer deaths (correlation 0.03).

**What to do.** Ask each of the nine for a plan for one service, the one in the last column.

Report: `report_facility`. Dashboard page: Hospital Overview.

### 5. New York City is expensive, and Western New York is catching up

| Region in 2024 | Costs per discharge | Change | Costs index | Stay index |
|---|---|---|---|---|
| New York City | $32,654 | +3.3% | 1.20 | 1.03 |
| Long Island | $25,071 | +8.7% | 0.96 | 0.93 |
| Hudson Valley | $23,234 | +2.0% | 0.96 | 1.00 |
| Western NY | $20,045 | +20.1% | 0.77 | 1.00 |
| Finger Lakes | $18,976 | +9.9% | 0.70 | 1.08 |
| Central NY | $18,027 | +5.7% | 0.73 | 0.95 |
| Southern Tier | $16,956 | +7.4% | 0.63 | 0.94 |
| Capital/Adirondacks | $15,777 | +1.0% | 0.59 | 0.91 |

Here the index compares with the whole state. A patient with the same condition costs twice as much in New York City as in the Capital region. Wages and rents are likely reasons, but the files cannot show it.

In Western New York the costs per discharge rose 20.1 percent in one year. Two hospitals lead it: Buffalo General Medical Center (+41 percent) and Mercy Hospital of Buffalo (+50 percent). At Olean General Hospital they more than doubled.

**What to do.** Ask these three hospitals first if they changed the way they report costs. A jump this large can come from accounting.

Report: `report_region`, `report_facility`. Dashboard page: Hospital Overview.

## For the COO

### 6. Long stays fill 2,324 beds a day

| Service in 2024 | Beds used by longer stays |
|---|---|
| Mental health | 299 |
| Severe infections | 262 |
| Heart and circulation | 245 |
| Brain and nerves | 239 |
| Bones and joints | 204 |
| All services | 2,324 |

The number was 1,903 in 2021, and it grew every year. 26 hospitals are above their region in both costs and stays. They hold 1,051 of these beds.

**What to do.** Count the patients who are ready to leave and still wait, and write down what each one waits for. Begin with mental health.

Look at where patients go next, too. Patients who leave for a nursing home or rehab are 12 percent of all stays, but 21 percent of all costs. Their next bed has to be ready in time.

Report: `report_service_line`, `report_care_path`. Dashboard page: Service Overview, Financial Overview, Patient Overview.

### 7. Severe infections grow fastest and cost most above average

| Service in 2024 | Cost gap | More stays than last year |
|---|---|---|
| Severe infections | $884 M | 15,580 |
| Heart and circulation | $815 M | 8,210 |
| Bones and joints | $528 M | 4,470 |
| Brain and nerves | $485 M | 8,590 |
| Lungs and breathing | $441 M | 1,110 |

**What to do.** Bring the five best and the five most expensive hospitals for severe infections together and compare the first 24 hours of care.

Report: `report_service_line`. Dashboard page: Service Overview.

## For the CMO

### 8. One in three deaths in hospital is septicemia

| Septicemia | 2021 | 2024 |
|---|---|---|
| Discharges | 140,868 | 163,590 |
| Death rate | 14.9% | 11.1% |
| Average length of stay | 9.7 days | 9.0 days |
| Total costs | $5.1 B | $6.7 B |

It is 7.4 percent of stays, 11.5 percent of costs and 33.3 percent of deaths in hospital. Care is getting better, but stays rose 10.1 percent in the last year alone.

**What to do.** Early detection can save lives and money at the same time. The next diagnosis causes 5 percent of deaths.

Report: `report_diagnosis`. Dashboard page: Service Overview.

### 9. Eleven hospitals have far more deaths than expected in every year

| Hospital | Deaths in 2024 | Expected | Index |
|---|---|---|---|
| Calvary Hospital | 2,058 | 267 | 7.70 |
| St. Joseph's Medical Center | 67 | 32 | 2.09 |
| Nassau University Medical Center | 291 | 152 | 1.91 |
| Montefiore New Rochelle Hospital | 183 | 99 | 1.85 |
| St Johns Episcopal Hospital So Shore | 375 | 213 | 1.76 |
| Brookdale Hospital Medical Center | 629 | 369 | 1.70 |
| Maimonides Midwood Community Hospital | 227 | 149 | 1.52 |
| Arnot Ogden Medical Center | 270 | 181 | 1.49 |
| Glens Falls Hospital | 446 | 310 | 1.44 |
| Westchester Medical Center | 804 | 601 | 1.34 |
| Crouse Hospital | 676 | 510 | 1.32 |

This is a reason to read the cases, not a verdict. Calvary cares for dying patients, so its number is no surprise. Others may have a hospice unit or record severity with less care. The index does not know this.

**What to do.** Take 30 deaths from each hospital except Calvary and let doctors from another hospital read them.

Report: `report_facility`. Dashboard page: Hospital Overview.

### 10. Patients with addiction leave before the care is finished

| Group in 2024 | Left against advice |
|---|---|
| Alcohol and drug use | 18.5% |
| HIV | 16.2% |
| Self-Pay | 6.5% |
| Medicaid | 4.7% |
| Medicare | 1.8% |
| Commercial | 1.4% |
| All stays | 2.6% |

57,701 stays ended this way. The rate falls, from 2.75 to 2.63 percent.

**What to do.** Treat withdrawal from the first hour and offer a place in a treatment program before the patient leaves.

Report: `report_service_line`, `report_patient_group`. Dashboard page: Service Overview, Patient Overview.

### 11. Not every group gets the same result

| 2024 | Stay index | Left against advice | Low birth weight |
|---|---|---|---|
| Black/African American | 1.06 | 4.7% | 14.3% |
| Other Race | 1.00 | 2.5% | 9.7% |
| White | 0.98 | 2.0% | 6.8% |
| Multi-racial | 0.97 | 3.2% | 10.6% |

A Black newborn is twice as likely to weigh under 2,500 grams as a White newborn. Black patients also stay 6 percent longer than the regional average for the same cases.

**What to do.** Look at care before birth first, because low birth weight starts there. The data shows the difference but not the cause.

Report: `report_patient_group`. Dashboard page: Patient Overview.

## For the CTO

### 12. The numbers can be trusted, with two open warnings

All 41 critical checks passed. Discharges, patient days, charges, costs, deaths and emergency stays equal the totals of the publisher for every year.

| Warning | Rows | Effect on the reports |
|---|---|---|
| Costs above charges | 117,787 | BronxCare and Carthage Area Hospital report higher costs than charges for the whole year. Their costs look wrong, so they get `Check cost data` and do not count in the cost gap |
| Newborn with an adult age group | 188 | Too few to change any number |

**What to do.** Ask both hospitals to check their cost reports. With BronxCare the cost gap would be $0.6 billion higher.

Report: `report_quality`, `report_load`. Dashboard page: Data Quality Overview.

## Read these with care

| Fact | Why it matters |
|---|---|
| Costs are not adjusted for inflation | A part of every increase is general price growth |
| 2021 is an unusual year | COVID-19 stays fell from 83,574 to 18,290 since then. About 81 percent of the fall in deaths comes from that. Compare with 2022 or 2023 too |
| Costs are estimates of the publisher | They follow the way each hospital does its accounting |
| The average is not a target | A gap compares a hospital with the average of its region, and in a region with few hospitals it compares a hospital partly with itself |
| Severity is recorded by the hospital | `Extreme` fell from 11.1 to 8.3 percent of stays while `Major` rose. That looks like a change in how it is recorded. Indexes compare inside one year for this reason |
| Deaths are deaths in hospital | A hospital that moves dying patients to a hospice has a lower number |
| Charges are not costs | Hospitals billed $3.43 for each dollar of cost in 2024, and the ratio differs a lot between regions |
| Dates and patients are synthetic | Nothing here says anything about months, seasons or readmissions |

Every number was computed by the project on all rows. The definitions are in [measures](doc_measure.md) and the reports in [reports, dashboard and Genie](doc_report.md).

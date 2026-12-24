# Reports, dashboard and Genie

Everything here is built for a reader who has five minutes. It answers four questions in this order: how are we doing, what needs a decision, why, and where do I start?

## Who reads what

| Reader | Their question | Dashboard page | Reports |
|---|---|---|---|
| CEO | What needs a decision, and which hospitals stand out? | Summary, Hospitals | `report_action`, `report_scorecard`, `report_facility`, `report_region` |
| CFO | Why do costs change, and who pays? | Money | `report_cost_driver`, `report_high_cost`, `report_payer` |
| COO | Which services block beds and cost too much? | Services | `report_service_line` |
| CMO | Where do patients die or leave, and is care equal? | Services, Patients | `report_diagnosis`, `report_patient_group`, `report_facility` |
| CTO | Can we trust the numbers, and are they up to date? | Data trust | `report_quality`, `report_load` |

## The 12 reports

Ten are tables that the job rebuilds on every run. `report_quality` and `report_load` are views, so they show a problem at once. Every column is in the [data dictionary](doc_data_dictionary.md#report-columns).

| Report | One row is | Rows | It answers |
|---|---|---|---|
| `report_scorecard` | One year and measure | 40 | Are we better or worse than last year? |
| `report_action` | One decision for the latest year | 9 | What needs a decision, and who owns it? |
| `report_cost_driver` | One year, hospital and reason | 2,524 | Why did total costs change? |
| `report_high_cost` | One year, hospital and group of stays | 2,933 | How much do the most expensive stays cost? |
| `report_payer` | One year, hospital and payer group | 4,683 | Who pays? |
| `report_service_line` | One year, hospital and service | 17,403 | Which services cost more, stay longer or grow? |
| `report_facility` | One year and hospital | 824 | Which hospital stands out, and what should it work on? |
| `report_region` | One year and region | 32 | How do the regions compare? |
| `report_diagnosis` | One year and diagnosis | 1,918 | What causes stays, costs and deaths? |
| `report_patient_group` | One year, hospital and group of patients | 13,041 | Do all patients get the same result? |
| `report_quality` | One check, latest run | 44 | Which checks failed? |
| `report_load` | One load of one source file | 4 | What was loaded, and when? |

### How each report is calculated

**`report_scorecard`** takes ten measures from `metric_discharge` and compares each with the year before.

| Status | Rule |
|---|---|
| First year | There is no year before |
| Stable | The change is under 1 percent |
| Better, Worse | The measure has a good direction, for example fewer deaths |
| Higher, Lower | The measure has no good direction, for example the number of discharges |

**`report_cost_driver`** splits the change in total costs into four reasons. For each hospital and diagnosis group it changes one thing at a time and keeps the rest as it was last year.

| Reason | What it measures |
|---|---|
| Number of stays | More or fewer stays at last year's average costs of the hospital |
| Type of cases | More or fewer stays in expensive diagnosis groups |
| Length of stay | Longer or shorter stays, at last year's cost per day |
| Cost per day | A higher or lower cost per day |

The four add up exactly to the change in total costs, for one hospital, a region and the state. A diagnosis group that is new in a hospital has no last year, so it counts under type of cases. A hospital that is new counts under number of stays.

**`report_high_cost`** sorts all stays of the state in one year by costs and cuts them at 1, 5 and 20 percent.

**`report_service_line`** compares the costs and days of each hospital and service with the [expected values](doc_measure.md#expected-values) of its region. What is above goes into `costs_gap` and `bed_gap_count`. What is below counts as zero, so a good service does not hide a problem in another one.

**`report_facility`** adds up the services of a hospital and gives it one thing to work on:

| `focus_area` | Rule, from top to bottom | Hospitals in 2024 | Cost gap | Beds |
|---|---|---|---|---|
| Too small to judge | Fewer than 1,000 discharges in the year | 36 | $63 M | 112 |
| Check cost data | Total costs are higher than total charges | 2 | Not counted | 16 |
| Shorten stays | Costs index and stay index above 1.05 | 26 | $2,330 M | 1,051 |
| Lower cost per day | Only the costs index above 1.05 | 26 | $2,705 M | 121 |
| Free up beds | Only the stay index above 1.05 | 22 | $144 M | 657 |
| On track | Neither | 93 | $506 M | 366 |

`is_mortality_high` marks a hospital with at least 1,000 discharges, a mortality index of 1.25 or more, and more deaths above the expected number than chance explains (three times its square root). `mortality_high_year_count` counts the years in which that happened.

**`report_action`** reads the other reports and writes nine decisions. The rules are fixed and the numbers, names and hospitals follow the data. The next step for the CFO changes with the largest reason, so next year it may tell the CFO something else.

## Dashboard

`dashboard_discharge` has six pages. It always shows the latest year, so nobody has to choose one. Two filters, Region and Hospital, turn the state view into the view of one hospital.

| Page | Title | What it shows | Filters |
|---|---|---|---|
| Summary | How are New York hospitals doing? | Four numbers, nine decisions, the scorecard | No, whole state |
| Money | Why do costs change, and who pays? | Reasons for the change, cost per day, expensive stays, payers | Yes |
| Hospitals | Which hospitals should we look at first? | Largest gaps, stay against price, regions, a table to find one hospital | Yes |
| Services | Which services need attention? | Cost gap, beds and growth by service, diagnoses with the most deaths | Yes, except the diagnosis table |
| Patients | Do all patients get the same care? | Age, stay by race, leaving and emergency arrivals by payer, birth weight | Yes |
| Data trust | Can we trust these numbers? | Checks and loads | No |

On the Hospitals page the two region charts follow the Region filter only.

### How it is designed

| Principle | What we did |
|---|---|
| Answer first | The first page holds the numbers and the decisions. Detail comes on the next pages |
| One page, one question | Every page and chart has a question as its title, and the chart is the answer |
| Few choices | Five tiles at the top at most, and two filters. More choice makes people slower |
| Compare, always | A number alone says little. The scorecard shows last year, an index shows the regional average, and a sorted chart shows the others |
| Recognize, do not remember | The line under a title explains the chart. Nobody has to know what an index is |
| Colour has a meaning | Orange marks a gap or a problem, blue is normal, grey is the background. Status is also written as a word, so it works for colour-blind readers |
| Same place, same thing | Title, explanation, numbers, charts, table and next step come in the same order on every page |
| Largest first | Bars and tables are sorted, so the eye lands on the most important row |
| It is about me | Choosing your own hospital makes the numbers personal, and the table names what it should work on |
| A reason to go on | The last line of every page points to the next question |
| Honest | Bars start at zero, warnings are visible, and limits are written next to the number they belong to |

The dashboard should make people curious, not push them. It has no alarm colours for normal values and does not hide bad news.

### Change it

The definition is `src/dashboard/dashboard_discharge.lvdash.json`. It reads only the reports. Table names in it have no catalog, because `resources/dashboard_discharge.yml` sets the catalog of the target.

Edit the dashboard in Databricks and bring the change back to the repository:

```bash
databricks bundle generate dashboard --resource dashboard_discharge --force
```

## Genie

`genie_discharge` answers questions in plain language. It reads `metric_discharge`, `report_action`, `report_cost_driver`, `report_facility` and `report_service_line`, so every answer uses the documented measures.

| Part | Content |
|---|---|
| Sample questions | 6 questions of an executive, shown to a new user |
| Instructions | Answer in one or two sentences first, compare, use the latest year, how to read an index and a gap, which rows to leave out, and what to refuse |
| Example queries | 9 questions with their SQL |
| Benchmarks | 8 questions with the right SQL, to measure Genie after a change |
| Value matching | Switched on for names, so that "Medicaid" or "Mount Sinai" finds the stored value |

Questions to try:

- What needs a decision this year?
- Why did total costs change this year?
- Which hospitals have the largest cost gap, and where should they start?
- Which services use the most beds with long stays?
- How does Strong Memorial Hospital compare with its region?

Questions it should refuse, because the files do not hold the answer:

- How many patients were readmitted within 30 days?
- Which month has the most admissions?

After changing the instructions, run the benchmarks in the Genie space to see whether the answers got better or worse.

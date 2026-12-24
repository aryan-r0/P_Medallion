# Reports, dashboard and Genie

Everything here is built for a reader who has five minutes. It answers four questions in this order: how are we doing, what needs a decision, why, and where do I start? Whoever wants to know more asks the chatbot.

## Who reads what

| Reader | Their question | Dashboard page | Reports |
|---|---|---|---|
| CEO | What needs a decision, and which hospitals stand out? | Executive Overview, Hospital Overview | `report_action`, `report_scorecard`, `report_facility`, `report_region` |
| CFO | Why do costs change, and who pays? | Financial Overview | `report_cost_driver`, `report_ai_driver`, `report_high_cost`, `report_payer`, `report_care_path` |
| COO | Which services block beds and cost too much? | Service Overview | `report_service_line` |
| CMO | Where do patients die or leave, and is care equal? | Service Overview, Patient Overview | `report_diagnosis`, `report_patient_group`, `report_patient_mix`, `report_facility` |
| CTO | Can we trust the numbers, and are they up to date? | Data Quality Overview | `report_quality`, `report_load` |
| Everybody | What does this page say, and what does this word mean? | All pages | `report_ai_summary`, `report_guide` |

## The 17 reports

Fifteen are tables that every run rebuilds. `report_quality` and `report_load` are views, so they show a problem at once. Every column is in the [data dictionary](doc_data_dictionary.md#report-columns).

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
| `report_care_path` | One year, hospital, payer group, kind of care and place after the stay | 47,628 | Where does the money go? |
| `report_patient_mix` | One year, hospital, age group, gender, severity and way of arrival | 52,019 | Who are our patients, and how ill are they? |
| `report_guide` | One page, chart, word, report or fact about the data | 85 | What does this mean? |
| `report_ai_driver` | One group of stays, last two years | Depends on the data | Which groups add the most costs? |
| `report_ai_summary` | One dashboard page | 6 | What does this page tell me? |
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

**`report_care_path`** follows the costs from the payer to the kind of care to the place where the patient goes next. Births are the services Pregnancy and childbirth and Newborns. Mental health and addiction are Mental health and Alcohol and drug use. Everything else is Surgery when the diagnosis group is surgical, and Medical care when it is not.

**`report_patient_mix`** counts stays and deaths by age, gender, severity and way of arrival. `is_severe` means severity Major or Extreme.

**`report_guide`** is a fixed list in the cell `report_guide` of the gold notebook. The dashboard shows a part of it on the Data Quality Overview page, and the chatbot reads all of it. After you rename a page or a chart, change its row here too. The test `test_guide_explains_every_page_and_chart` fails when one is missing.

The two AI reports are described [below](#ai-parts).

## Dashboard

The Hospital Discharge Dashboard has six pages. It always shows the latest year, so nobody has to choose one. Two filters, Region and Hospital, turn the state view into the view of one hospital.

| Page | Question it answers | Filters |
|---|---|---|
| Executive Overview | How are New York hospitals doing? | No, whole state |
| Financial Overview | Why do costs change, and who pays? | Yes, except the AI ranking |
| Hospital Overview | Which hospitals should we look at first? | Yes |
| Service Overview | Which services need attention? | Yes, except the diagnosis table |
| Patient Overview | Do all patients get the same care? | Yes |
| Data Quality Overview | Can we trust these numbers? | No |

On the Hospital Overview page the region charts follow the Region filter only. The AI texts always describe the whole state.

Every page has the same order: title, AI summary, numbers, charts, table, questions for the chatbot, next page.

### Every visual

Charts marked with ★ are custom charts, written in Vega-Lite inside the dashboard. Many of them have no built-in version in Databricks. The others are custom too, so that order, labels and colours follow the same rules everywhere. They need one workspace setting, see [operation](doc_operation.md#ai-and-custom-charts).

**Executive Overview**

| Question | Visual | Reads |
|---|---|---|
| The numbers at the top | 5 counters | `report_facility`, `report_scorecard` |
| AI summary | Three sentences written by AI | `report_ai_summary` |
| What needs a decision? | Table | `report_action` |
| What moved since last year? | Lollipop chart ★ | `report_scorecard` |
| How much of the growth is price? | Column chart with a line ★ | `report_service_line` |
| What grew fastest? | Line chart | `report_scorecard` |
| Better or worse than last year? | Table | `report_scorecard` |

**Financial Overview**

| Question | Visual | Reads |
|---|---|---|
| The numbers at the top | 3 counters | `report_cost_driver`, `report_high_cost` |
| AI summary | Three sentences written by AI | `report_ai_summary` |
| Why did costs change this year? | Waterfall chart ★ | `report_cost_driver` |
| Which groups add the most costs? | Bar chart | `report_ai_driver` |
| Where does the money go? | Sankey chart ★ | `report_care_path` |
| Who pays for the care? | Pie chart | `report_care_path` |
| How much do the most expensive stays cost? | Stacked bar chart ★ | `report_high_cost` |
| Where is the cost of one day heading? | Area chart with a trend line ★ | `report_service_line` |
| Which regions became more expensive? | Range chart ★ | `report_service_line` |
| Which payer is growing? | Stacked area chart | `report_payer` |

**Hospital Overview**

| Question | Visual | Reads |
|---|---|---|
| The numbers at the top | 4 counters | `report_facility` |
| AI summary | Three sentences written by AI | `report_ai_summary` |
| How few hospitals hold most of the gap? | Pareto chart ★ | `report_facility` |
| Where is care expensive? | County map ★ | `report_service_line` |
| How far is each hospital from its region? | Dumbbell chart ★ | `report_facility` |
| Is it the stay or the price? | Bubble chart | `report_facility` |
| How different are hospitals in one region? | Box plot ★ | `report_facility` |
| Where do costs per discharge rise fastest? | Bar chart | `report_region` |
| Find your hospital | Table | `report_facility` |

**Service Overview**

| Question | Visual | Reads |
|---|---|---|
| The numbers at the top | 3 counters | `report_service_line` |
| AI summary | Three sentences written by AI | `report_ai_summary` |
| Which services grow and cost too much? | Bubble chart with labels ★ | `report_service_line` |
| Which services use the most money? | Radial chart ★ | `report_service_line` |
| Which services are expensive in which region? | Heatmap ★ | `report_service_line` |
| Which services climb the cost ranking? | Bump chart ★ | `report_service_line` |
| Do patients stay longer than before? | Radar chart ★ | `report_service_line` |
| Which services block the most beds? | Bar chart | `report_service_line` |
| Which diagnoses cause the most deaths? | Table | `report_diagnosis` |

**Patient Overview**

| Question | Visual | Reads |
|---|---|---|
| The numbers at the top | 3 counters | `report_patient_mix` |
| AI summary | Three sentences written by AI | `report_ai_summary` |
| Who are our patients? | Population pyramid ★ | `report_patient_mix` |
| Who is most at risk? | Heatmap ★ | `report_patient_mix` |
| How many emergencies are very ill? | Funnel chart ★ | `report_patient_mix` |
| Where do 100 patients go after the hospital? | Waffle chart ★ | `report_care_path` |
| Who stays longer for the same illness? | Lollipop chart ★ | `report_patient_group` |
| Which newborns are too light? | Bar chart | `report_patient_group` |
| Who leaves before the care is finished? | Bar chart | `report_patient_group` |
| Who arrives through the emergency department? | Bar chart | `report_patient_group` |

**Data Quality Overview**

| Question | Visual | Reads |
|---|---|---|
| The numbers at the top | 3 counters | `report_quality` |
| AI summary | Three sentences written by AI | `report_ai_summary` |
| How healthy is the data? | Gauge ★ | `report_quality` |
| Which tables need attention? | Status grid ★ | `report_quality` |
| Did every row arrive? | Bullet chart ★ | `report_load` |
| How old is the source? | Timeline ★ | `report_load` |
| Is the data up to date? | Table | `report_load` |
| Which checks need attention? | Table | `report_quality` |
| What do the words mean? | Table | `report_guide` |

A chart type is only used when it answers its question better than a bar chart. That is why there is no 3D chart, no word cloud and no chart with two different scales.

### How it is designed

| Principle | What we did |
|---|---|
| Answer first | The first page holds the numbers and the decisions. Detail comes on the next pages |
| One page, one question | Every page starts with its question and every chart has one as its title. The chart is the answer |
| Few choices | Five numbers at the top at most, and two filters. More choice makes people slower |
| Variety with a reason | A new kind of chart wakes up attention, so every page mixes several. The question decides the chart, and the line under the title says how to read it |
| Compare, always | A number alone says little. The scorecard shows last year, an index shows the regional average, and a sorted chart shows the others |
| Recognize, do not remember | The line under a title explains the chart. Nobody has to know what an index is |
| One colour theme | All pages, charts and tables use the same few colours. Blue is normal or better, orange means look here, grey is the background or an earlier year. Status is also written as a word or shown by position, so it works for colour-blind readers |
| Same place, same thing | Title, explanation, numbers, charts, table and next step come in the same order on every page |
| Largest first | Bars and tables are sorted, so the eye lands on the most important row |
| Help is one click away | Every page suggests three questions for the chatbot, so nobody starts with an empty box |
| It is about me | Choosing your own hospital makes the numbers personal, and the table names what it should work on |
| A reason to go on | The last lines of every page suggest the next question and the next page |
| Honest | Bars start at zero, warnings are visible, and limits are written next to the number they belong to |

The dashboard should make people curious, not push them. It has no alarm colours for normal values and does not hide bad news.

### Change it

Change the dashboard directly in Databricks. `run_discharge` never overwrites it, see [operation](doc_operation.md#change-the-dashboard-or-the-chatbot). The original definition is `src/dashboard_discharge.json`, and it reads only the reports.

The theme is in the settings of the dashboard, under **Theme**. These are its colours:

| Colour | Code | Meaning |
|---|---|---|
| Blue | `#257de0` | Normal, better or below average. The latest year |
| Dark blue | `#1b4f96` | The first or largest group, and totals |
| Light blue | `#8fbcf0` | A second group next to blue |
| Orange | `#f47230` | Look here: worse, above average or a raised cost |
| Dark orange | `#9a3412` | A failed check |
| Grey | `#a9b1b8` | Neutral, an earlier year or a comparison |

To change a custom chart, open it in the dashboard editor and change its Vega-Lite text. The [Vega-Lite examples](https://vega.github.io/vega-lite/examples/) show what each part does.

## AI parts

| Part | Where | What it does | How it works |
|---|---|---|---|
| AI summary | Top of every page | Says in three sentences what the numbers show, why it matters and what to check next | `report_ai_summary`. SQL calculates the facts, and `ai_gen` writes the text |
| AI ranking | Financial Overview, "Which groups add the most costs?" | Finds the groups that added most to the change in costs since last year | `report_ai_driver`. `ai_top_drivers` compares every region, service, payer, age and severity |
| Chatbot | "Ask Genie" at the top of the dashboard | Answers questions in plain language | Hospital Discharge Assistant, see below |

What keeps the AI honest:

- The model never sees a single stay. It gets a few finished facts per page and is told to use only those and to calculate nothing.
- The rules for a cost gap and for differences between groups are part of the request, so the text does not promise savings or claim unequal treatment.
- The groups in the AI ranking overlap. A stay of an older Medicare patient counts under Medicare and under 70 or Older, so the bars must not be added up.
- An AI text can still be wrong. When a text and a chart differ, the chart is right.

To change the style of the texts, change the sentences in `ai_gen(...)` at the end of the cell `report_ai_summary` in the gold notebook. To switch both off, set `is_ai_enabled` to `false`, see [operation](doc_operation.md#ai-and-custom-charts).

One more AI feature is left off on purpose. Databricks can write "Key Insights" on a dashboard when somebody opens it. It is a beta, an administrator has to allow it, and it only works when the dashboard uses the permissions of its publisher instead of its reader. That is a decision for your administrator. If you want it, publish the dashboard again in Databricks and choose to share your data permissions.

## Genie

The Hospital Discharge Assistant is the chatbot. It answers questions about the reports, the dashboard, the data, the insights and the measures. It reads all 17 reports and `metric_discharge`, so every answer uses the documented measures, and every answer shows its SQL.

| Where | How |
|---|---|
| In the dashboard | Click "Ask Genie" at the top of any page. Every page shows three questions to start with |
| On its own | Open **Genie** in the sidebar and choose Hospital Discharge Assistant |

| Part | Content |
|---|---|
| Sample questions | 10 questions, shown to a new user |
| Instructions | Answer in one or two sentences first, compare, use the latest year, how to read an index and a gap, where to look up an explanation, which rows to leave out, and what to refuse |
| Example queries | 21 questions with their SQL |
| Benchmarks | 12 questions with the right SQL, to measure Genie after a change |
| Value matching | Switched on for names, so that "Medicaid" or "Mount Sinai" finds the stored value |

Two things to know:

- Genie does not see the filters of the dashboard. Name the hospital or region in the question.
- Genie uses the permissions of the person who asks. Give your readers access to the Genie space and to the `gold` schema, as described in [operation](doc_operation.md#give-people-access).

Questions to try:

- What needs a decision this year?
- Why did total costs change this year?
- Which hospitals have the largest cost gap, and where should they start?
- Which services use the most beds with long stays?
- How does Strong Memorial Hospital compare with its region?
- What does cost gap mean?
- How do I read the funnel chart?
- Where do Medicare patients go after surgery, and what does it cost?
- Can I trust these numbers?

Questions it should refuse, because the files do not hold the answer:

- How many patients were readmitted within 30 days?
- Which month has the most admissions?

After changing the instructions, run the benchmarks in the Genie space to see whether the answers got better or worse.

# Reports, dashboard and Genie

## Reports

Each report is a view in the gold schema, so it is always current. Open one in the SQL editor, connect Power BI or Tableau to it, or export it.

| Report | One row is | Use it to |
|---|---|---|
| `report_year` | One year | Follow the state over time, with growth rates |
| `report_county` | One year and county | Compare regions and counties |
| `report_facility` | One year and hospital | See everything about one hospital |
| `report_facility_benchmark` | One year and hospital | Compare hospitals after adjusting for their patients |
| `report_diagnosis` | One year and CCSR diagnosis | Find what fills the beds |
| `report_procedure` | One year and CCSR procedure | Find what is done most |
| `report_drg` | One year and DRG | Find where the money goes |
| `report_patient_profile` | One year, age group, gender, race and ethnicity | Compare groups of patients |
| `report_payer` | One year and primary payer | Compare payers and their share |
| `report_newborn` | One year and region | Follow births and low birth weight |
| `report_load` | One load of one dataset | See what was loaded, when and how |
| `report_quality` | One check, latest run | See whether the data can be trusted |

```sql
SELECT facility_name, discharge_count, length_of_stay_index, costs_index
FROM sparcs_dev.gold.report_facility_benchmark
WHERE discharge_year = 2024
  AND discharge_count >= 5000
ORDER BY costs_index;
```

## Dashboard

`dashboard_discharge` has six pages. The filters for discharge year, hospital service area and hospital county apply to every page except Data quality.

| Page | Question | Content |
|---|---|---|
| Overview | How big is this and where is it going? | Discharges, hospitals, patient days, average stay, total and average costs, mortality and emergency rates, trends by year, regions and top 15 diagnoses |
| Hospitals | Which hospitals differ from what their patients explain? | Costs and stay by region, and the benchmark table with the three indexes |
| Clinical | How sick are the patients and what is done for them? | Severity by year, mortality by risk, major diagnostic categories, mortality of the top diagnoses, top procedures, destinations |
| Payers and costs | Who pays and what does it cost? | Charges and costs, payer mix by year, average costs by payer, top 15 DRGs by costs |
| Patients | Who are the patients? | Newborns, birth weight, age, race, gender, emergency use and leaving against advice |
| Data quality | Can I trust this? | Result of every check and every load |

Its definition is `src/dashboard/dashboard_discharge.lvdash.json`. It reads `view_discharge`, `report_facility_benchmark`, `report_quality` and `report_load`. Table names in it have no catalog, because `resources/dashboard_discharge.yml` sets the catalog of the target.

To change it, edit it in Databricks and bring the change back to the repository:

```bash
databricks bundle generate dashboard --resource dashboard_discharge --force
```

## Genie

`genie_discharge` answers questions in plain language. It can only see `metric_discharge` and `report_facility_benchmark`, so every answer uses the documented measures.

| Part | Content |
|---|---|
| Sample questions | 6 questions shown to a new user |
| Instructions | What a row is, costs against charges, how to use the indexes, which rows to leave out, and to refuse questions the synthetic columns cannot answer |
| Example queries | 8 questions with their SQL |
| Benchmarks | 6 questions with the right SQL, to measure Genie after a change |
| Value matching | Switched on for 14 columns, so that "Medicaid" or "Mount Sinai" finds the stored value |

Questions to try:

- How many discharges were there each year and what did they cost?
- Which large hospitals have the lowest costs index in 2024?
- What share of discharges does each primary payer group cover?
- What is the low birth weight rate by hospital service area?

Questions it should refuse, because the files do not hold the answer:

- How many patients were readmitted within 30 days?
- Which month has the most admissions?

After changing the instructions, run the benchmarks in the Genie space to see whether the answers got better or worse.

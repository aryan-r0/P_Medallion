# Operation

Everything here happens inside Databricks, in the browser.

## Run the project

**1. Verify your account.** This step is only for Databricks Free Edition. Click **Verify identity** in the top bar and sign in with LinkedIn. Free Edition only lets notebooks reach a [list of trusted sites](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations), and verified accounts get higher limits. If the button is not there, go on.

**2. Import the project.** In the sidebar, open **Workspace** and find your home folder. Right-click it, choose **Import**, select `P_Medallion.zip` and click **Import**. A folder `P_Medallion` with six files appears.

| File | What it is |
|---|---|
| `run_discharge` | Runs everything. The only file you need to open |
| `bronze_discharge` | Downloads the data and stores it as published |
| `silver_discharge` | Cleans and checks the data |
| `gold_discharge` | Builds the star schema, the measures and the 17 reports |
| `dashboard_discharge.json` | The definition of the dashboard |
| `genie_discharge.json` | The definition of the chatbot |

**3. Run it.** Open `run_discharge`, choose **Serverless** as the compute and click **Run all**. The first run downloads four years, so it takes much longer than the next ones. It is finished when the last cell prints `Ready`.

**4. Open the result.** Open **Dashboards** in the sidebar and choose **Hospital Discharge Dashboard**. Click **Ask Genie** at the top to ask the chatbot a question. The chatbot is also under **Genie** in the sidebar, with the name **Hospital Discharge Assistant**.

**5. Check the numbers.** Open the SQL editor and run this. It returns 8,561,184.

```sql
SELECT count(*) FROM sparcs_dev.gold.fact_discharge;
```

## Keep it up to date

Open `run_discharge` and click **Run all** again whenever you like. Only what changed at the source is downloaded.

To do this automatically, click **Schedule** at the top right of `run_discharge` and choose, for example, the first day of every month at 06:00 in Asia/Kolkata. New York State publishes new files about once a year, so once a month is enough.

## When something fails

Fix the cause and click **Run all** in `run_discharge` again. That is always safe. Finished work is not repeated, and years that are complete are not downloaded twice.

The error in `run_discharge` has a link to the notebook that failed. These are the messages you can find there:

| Message | Meaning | What to do |
|---|---|---|
| `Failed to resolve 'health.data.ny.gov'` or `Temporary failure in name resolution` | Free Edition blocks the source for your account | Verify the account in step 1 and try again. [One user](https://github.com/VirtueMe/stavangerparking/issues/121) got access two days after verifying |
| Compute stops because of the daily quota | Free Edition has a limit for each day | Run everything again the next day |
| `Gold failed and runs again without the AI texts` | The AI functions are not available or were busy | Nothing. All numbers are complete and only the AI boxes are empty. Run everything again later to fill them |
| `Hospital Discharge Assistant is missing` | The chatbot could not be created | Read the reason in the message. The dashboard works without it. To connect the chatbot later, delete the dashboard and run everything again |
| `StopIteration` in the cell `definition` | The workspace has no SQL warehouse | Create one under **SQL Warehouses** and run everything again |
| A chart shows a message instead of a chart | Custom charts are switched off | See [AI and custom charts](#ai-and-custom-charts) |
| `expected ... rows, landed ..., source may have changed` | The publisher changed the file during the download | Run everything again |
| `source has ... rows, bronze has ...` | Bronze does not match the source after a merge | Look at `bronze.log_load`, then run everything again to repeat the load |
| `Failed checks: ...` | A critical check found bad rows | Read the check in [data quality](doc_quality.md), fix the rule in silver, run again |
| `CAST_INVALID_INPUT` in `clean_discharge` | The publisher sent a value in a new format | Add a rule for it in the silver notebook |
| `Metastore storage root URL does not exist` in the bronze notebook | The workspace has no default storage | Create the catalog once in Catalog Explorer with a storage location, then run everything again |
| `429 Too Many Requests` | The public API limits anonymous callers | Nothing. The notebook waits and tries again |

## AI and custom charts

The numbers, tables and built-in charts work in every workspace. Two extras depend on the workspace:

| Extra | What it needs | When it is missing |
|---|---|---|
| AI summary and AI ranking | [AI Functions](https://learn.microsoft.com/azure/databricks/large-language-models/ai-functions), which are not available in every region | `run_discharge` prints a message and builds everything else. The AI boxes on the dashboard stay empty |
| 25 custom charts | [Custom visualizations](https://learn.microsoft.com/azure/databricks/dashboards/manage/visualizations/custom-visualizations), a public preview | The boxes of these charts show a message instead of a chart. Look for the feature on the [Previews page](https://learn.microsoft.com/azure/databricks/admin/workspace-settings/manage-previews) |

In some workspaces an administrator also has to switch on "Predictive AI Functions" on the same page before `ai_top_drivers` works.

Every run asks the model for six short texts, one per page. This costs very little, but it is not free. To switch the AI off, type `false` in the box `is_ai_enabled` at the top of `run_discharge`.

## Change the dashboard or the chatbot

Change them directly in Databricks. `run_discharge` only creates them when they are missing, so it never overwrites your changes.

To go back to the original, delete the dashboard or the chatbot in Databricks and run `run_discharge` again. When you delete the chatbot, delete the dashboard too, because the dashboard holds the link to it.

## Give people access

The dashboard and the chatbot use the permissions of the person who looks at them. A reader needs four things:

| What | Where |
|---|---|
| Read the gold schema | The SQL below |
| Can use the SQL warehouse | Permissions of the warehouse |
| Can view the dashboard | Share button of the dashboard |
| Can view and run Genie | Share button of the Genie space |

```sql
GRANT USE CATALOG ON CATALOG sparcs_dev TO `your-group`;
GRANT USE SCHEMA, SELECT ON SCHEMA sparcs_dev.gold TO `your-group`;
```

Nobody needs access to bronze or silver to read a report.

## Common changes

| I want to | Change |
|---|---|
| Add a year | Add the dataset id to `DATASET_IDS` in the cell `land_function` of the bronze notebook |
| Use another catalog | The box `catalog` at the top of `run_discharge`. For a second copy next to the first, import the .zip into another folder and change `GENIE_TITLE` in the cell `definition` |
| Use another warehouse | `warehouse_id` in the cell `definition` of `run_discharge` |
| Rename the dashboard or the chatbot | `DASHBOARD_TITLE` and `GENIE_TITLE` in the cell `definition` of `run_discharge` |
| Change a cleaning rule | Silver notebook, cell `clean_discharge`, then [run again from bronze](doc_incremental_load.md#run-everything-again-from-bronze) |
| Change a group of payers or dispositions | Gold notebook, cell `dim_payer` or `dim_disposition` |
| Add or change a measure | Gold notebook, cell `metric_discharge` |
| Change the rule for a focus area | Gold notebook, the last `CASE` in the cell `report_facility` |
| Change a decision or its next step | Gold notebook, cell `report_action` |
| Rename a service | Gold notebook, `service_line` in the cell `dim_drg` |
| Use a Socrata app token for a higher API limit | Add `session.headers["X-App-Token"] = "..."` in `create_session` in the bronze notebook, and read the token from a Databricks secret. The API works without one |
| Change the style of the AI texts | Gold notebook, the sentences in `ai_gen` in the cell `report_ai_summary` |
| Explain a new word to the chatbot | Gold notebook, one row in the cell `report_guide` |
| Teach the chatbot a question | Add it in Databricks, in the settings of the Genie space |
| Add a report | One cell in the gold notebook before `report_guide`, one row in `report_guide`, and the new table in the settings of the Genie space |
| Add a column to a table that exists | `ALTER TABLE ... ADD COLUMN`, then the cell of that table |

## Undo everything

This deletes all tables and all downloaded files of the project:

```sql
DROP CATALOG sparcs_dev CASCADE;
```

Then delete the dashboard, the chatbot and the folder `P_Medallion` in Databricks.

## Tests

`tests/test_pipeline.py` runs the three real notebooks, from the API reader to the reports, on a small made-up source with a local Spark. It needs Java 17 or 21 and no Databricks account. `tests/test_dashboard.py` checks the dashboard, the guide and the chatbot against each other. `tests/test_run.py` runs `run_discharge` against a stand-in for the Databricks workspace. Both take a second. You do not need the tests to run the project.

```bash
pip install -r tests/requirements.txt
pytest tests
```

| Test | Proves |
|---|---|
| `test_first_load_cleans_and_models_every_row` | Full load, cleaning rules, no column lost, star schema filled, and no AI text when the AI is switched off |
| `test_reports_explain_the_change_in_costs_and_list_actions` | The reasons add up to the change in costs, expected values add up to real ones, every decision is filled, the new reports hold the same total costs, and every page has an AI summary |
| `test_rerun_without_source_change_loads_nothing` | A second run changes nothing, and nothing is downloaded when landing is switched off |
| `test_updates_and_inserts_load_incrementally` | Only changed and new rows are downloaded, and a new source column is accepted |
| `test_deleted_source_row_leaves_gold_and_stays_in_bronze` | A withdrawn row leaves the reports and stays traceable |
| `test_critical_check_stops_the_pipeline` | Bad data stops before the gold notebook |
| `test_every_row_of_a_page_is_full` | The boxes of the dashboard leave no gap and do not overlap |
| `test_every_custom_chart_uses_the_fields_of_its_query` | A custom chart never points at a column that is not there |
| `test_guide_explains_every_page_and_chart` | Every page and chart has a row in `report_guide` |
| `test_chatbot_knows_every_report` | Every report is connected to Genie |
| `test_run_all_creates_everything_once` | The three notebooks run in order, the dashboard is linked to the chatbot, everything uses the chosen catalog, and a second run overwrites nothing |
| `test_run_all_continues_without_ai` | Without AI functions and without Genie, the dashboard is still created |
| `test_run_all_stops_when_gold_fails_twice` | A real error in gold is not hidden |

The local run differs from Databricks in a few places, all in `tests/conftest.py`: it uses simple stand-ins for `dbutils`, `ai_gen` and `ai_top_drivers`, skips the catalog and volume statements, removes key constraints, and creates the metric view without display names, formats and synonyms, because open source Spark does not support them yet.

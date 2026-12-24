# Operation

## What you need

| Need | Detail |
|---|---|
| A Databricks workspace | Unity Catalog and serverless compute switched on |
| A SQL warehouse | The project looks for one named `Serverless Starter Warehouse`, which new workspaces have |
| Permissions | Create a catalog, create a job, use the warehouse |
| Databricks CLI | Version 1.3.0 or later. Not needed when you deploy [in the browser](#free-edition) |
| Outbound internet access | Serverless compute must be able to reach `health.data.ny.gov` |

## AI and custom charts

The numbers, tables and built-in charts work in every workspace. Two extras depend on the workspace:

| Extra | What it needs | When it is missing |
|---|---|---|
| AI summary and AI ranking | [AI Functions](https://learn.microsoft.com/azure/databricks/large-language-models/ai-functions), which are not available in every region | The last two cells of the gold notebook fail and the run is marked as failed, but all other reports are complete. Set `is_ai_enabled` to `"false"` in `resources/job_discharge.yml` and deploy again. The job then skips them, and their boxes on the dashboard stay empty |
| 25 custom charts | [Custom visualizations](https://learn.microsoft.com/azure/databricks/dashboards/manage/visualizations/custom-visualizations), a public preview | The boxes of these charts show a message instead of a chart. Ask an administrator to look for the feature on the [Previews page](https://learn.microsoft.com/azure/databricks/admin/workspace-settings/manage-previews) |

In some workspaces an administrator also has to switch on "Predictive AI Functions" on the same page before `ai_top_drivers` works.

For one run only, use `databricks bundle run job_discharge --params is_ai_enabled=false`.

Every run asks the model for six short texts, one per page. This costs very little, but it is not free.

## First deployment

The dashboard and Genie read tables that the job creates, so the first deployment has two steps.

```bash
databricks auth login --host https://<your-workspace>

databricks bundle validate
databricks bundle deploy --select jobs.job_discharge
databricks bundle run job_discharge

databricks bundle deploy
databricks bundle summary
```

`databricks bundle summary` prints the links to the job, the dashboard and the Genie space.

After that, one command is enough for every change:

```bash
databricks bundle deploy
```

## Production

```bash
databricks bundle deploy --target prod --select jobs.job_discharge
databricks bundle run job_discharge --target prod
databricks bundle deploy --target prod
```

| | dev | prod |
|---|---|---|
| Catalog | `sparcs_dev` | `sparcs_prod` |
| Names | Start with `[dev your_name]` | As written |
| Schedule | Paused | First day of the month, 06:00 Asia/Kolkata |

The prod target deploys under your own user and runs as you. For a team, deploy it with a service principal.

## Give people access

The dashboard and the chatbot use the permissions of the person who looks at them. A reader needs four things:

| What | Where |
|---|---|
| Read the gold schema | The SQL below |
| Can use the SQL warehouse | Permissions of the warehouse |
| Can view the dashboard | Share button of the dashboard |
| Can view and run Genie | Share button of the Genie space |

```sql
GRANT USE CATALOG ON CATALOG sparcs_prod TO `your-group`;
GRANT USE SCHEMA, SELECT ON SCHEMA sparcs_prod.gold TO `your-group`;
```

Nobody needs access to bronze or silver to read a report.

## Free Edition

Everything runs inside Databricks Free Edition, in the browser. Nothing is installed or downloaded on your computer.

**1. Verify your account.** Click **Verify identity** in the top bar and sign in with LinkedIn. Free Edition only lets notebooks reach a [list of trusted sites](https://docs.databricks.com/aws/en/getting-started/free-edition-limitations), and verified accounts get higher limits. If the button is not there, go on.

**2. Get the project.** In the sidebar, open **Workspace** and your home folder. Click **Create**, then **Git folder**, and paste this address:

```
https://github.com/aryan-r0/P_Medallion.git
```

Click **Create Git folder**. The project is public, so no password or token is needed.

**3. Choose the branch.** If the folder only shows a `README.md`, the pull request is not merged yet. Click the branch name next to the folder name and choose `claude/project-thread-utc954`.

**4. Run the three notebooks.** Open the folder `src`. Open each notebook, choose **Serverless** as the compute and click **Run all**. Wait until one is finished before you start the next.

| Order | Notebook | What you see at the end |
|---|---|---|
| 1 | `bronze_discharge` | Four lines, one for each year, that end with `as full` |
| 2 | `silver_discharge` | The last cell, `check_silver`, has no error |
| 3 | `gold_discharge` | The cell `report_guide` and everything above it has no error |

**5. Create the dashboard, the chatbot and the job.** Open `databricks.yml`, click the **Deployments** icon, choose the target `dev` and click **Deploy**. All three then appear under **Bundle resources**. Click one to open it.

**6. Check the result.** Open the SQL editor and run this. It returns 8,561,184.

```sql
SELECT count(*) FROM sparcs_dev.gold.fact_discharge;
```

To load new data later, run the job `job_discharge` from **Bundle resources**, or run the three notebooks again. Only what changed at the source is downloaded.

| Problem | What to do |
|---|---|
| The cell `land_discharge` stops with `Failed to resolve 'health.data.ny.gov'` or `Temporary failure in name resolution` | Free Edition blocks the source for your account. Verify the account in step 1 and try again. [One user](https://github.com/VirtueMe/stavangerparking/issues/121) got access two days after verifying |
| Compute stops because of the daily quota | Open the same notebook the next day and click **Run all** again. Years that are complete are not downloaded twice |
| Only `report_ai_driver` or `report_ai_summary` fails | The AI function is not available. All other reports are complete, so go on with step 5. The AI boxes stay empty |
| A chart shows a message instead of a chart | See [AI and custom charts](#ai-and-custom-charts) |

## Common changes

| I want to | Change |
|---|---|
| Add a year | Add the dataset id to `DATASET_IDS` in the cell `land_function` of the bronze notebook |
| Use another warehouse | `warehouse_id` in `databricks.yml` |
| Use another catalog | `catalog` under the target in `databricks.yml` |
| Change the schedule | `schedule` in `resources/job_discharge.yml` |
| Change a cleaning rule | Silver notebook, cell `clean_discharge`, then [run again from bronze](doc_incremental_load.md#run-everything-again-from-bronze) |
| Change a group of payers or dispositions | Gold notebook, cell `dim_payer` or `dim_disposition` |
| Add or change a measure | Gold notebook, cell `metric_discharge` |
| Change the rule for a focus area | Gold notebook, the last `CASE` in the cell `report_facility` |
| Change a decision or its next step | Gold notebook, cell `report_action` |
| Rename a service | Gold notebook, `service_line` in the cell `dim_drg` |
| Use a Socrata app token for a higher API limit | Add `session.headers["X-App-Token"] = "..."` in `create_session` in the bronze notebook, and read the token from a Databricks secret. The API works without one |
| Switch the AI texts off or on | `is_ai_enabled` in `resources/job_discharge.yml` |
| Change the style of the AI texts | Gold notebook, the sentences in `ai_gen` in the cell `report_ai_summary` |
| Explain a new word to the chatbot | Gold notebook, one row in the cell `report_guide` |
| Teach the chatbot a question | One entry under `example_question_sqls` in `resources/genie_discharge.yml` |
| Add a report | One cell in the gold notebook before `report_guide`, one row in `report_guide` and one table in `resources/genie_discharge.yml` |
| Add a column to a table that exists | `ALTER TABLE ... ADD COLUMN`, then the cell of that table |

## When something fails

| Message | Meaning | What to do |
|---|---|---|
| `expected ... rows, landed ..., source may have changed` | The publisher changed the file during the download | Nothing. The notebook retries, and the next run starts clean |
| `source has ... rows, bronze has ...` | Bronze does not match the source after a merge | Look at `bronze.log_load`. Run the job again to repeat the load |
| `Failed checks: ...` | A critical check found bad rows | Read the check in [data quality](doc_quality.md), fix the rule in silver, run again |
| `CAST_INVALID_INPUT` in `clean_discharge` | The publisher sent a value in a new format | Add a rule for it in the silver notebook |
| `Metastore storage root URL does not exist` in the bronze notebook | The workspace has no default storage | Create the catalog once in Catalog Explorer with a storage location, then run the job again |
| `AI_FUNCTION...` or another error in `report_ai_summary` or `report_ai_driver` | The workspace has no AI Functions, or the model was busy | Repair the run. If it fails again, set `is_ai_enabled` to `"false"`. All other reports are complete |
| `429 Too Many Requests` | The public API limits anonymous callers | Nothing. The notebook waits and tries again |

## Coming from an earlier version of this project

Earlier versions had a fourth schema named `audit` and other gold tables. Copy the load log to bronze and remove the rest once. Bronze and silver keep their rows, and nothing is downloaded again.

```sql
CREATE TABLE sparcs_dev.bronze.log_load AS SELECT * FROM sparcs_dev.audit.log_load;
DROP SCHEMA sparcs_dev.audit CASCADE;
DROP SCHEMA sparcs_dev.gold CASCADE;
```

Then run the commands of the [first deployment](#first-deployment). Gold is built again from silver.

## Undo everything

```sql
DROP CATALOG sparcs_dev CASCADE;
```

```bash
databricks bundle destroy
```

Both delete everything the project created in that environment.

## Tests

`tests/test_pipeline.py` runs the three real notebooks, from the API reader to the reports, on a small made-up source with a local Spark. It needs Java 17 or 21 and no Databricks account. `tests/test_dashboard.py` checks the dashboard, the guide and the chatbot against each other and takes a second.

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

The local run differs from Databricks in a few places, all in `tests/conftest.py`: it uses simple stand-ins for `dbutils`, `ai_gen` and `ai_top_drivers`, skips the catalog and volume statements, removes key constraints, and creates the metric view without display names, formats and synonyms, because open source Spark does not support them yet.

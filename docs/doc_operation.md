# Operation

## What you need

| Need | Detail |
|---|---|
| A Databricks workspace | Unity Catalog and serverless compute switched on |
| A SQL warehouse | The project looks for one named `Serverless Starter Warehouse`, which new workspaces have |
| Permissions | Create a catalog, create a job, use the warehouse |
| Databricks CLI | Version 1.33.0 or later |
| Outbound internet access | Serverless compute must be able to reach `health.data.ny.gov` |

## AI and custom charts

The numbers, tables and built-in charts work in every workspace. Two extras depend on the workspace:

| Extra | What it needs | When it is missing |
|---|---|---|
| AI summary and AI ranking | [AI Functions](https://learn.microsoft.com/azure/databricks/large-language-models/ai-functions), which are not available in every region, and a Pro or serverless SQL warehouse | The two tasks `report_ai_summary` and `report_ai_driver` fail and the run is marked as failed, but all other reports are complete. Set `is_ai_enabled` to `"false"` in `databricks.yml` and deploy again. The job then skips them, and their boxes on the dashboard stay empty |
| 25 custom charts | [Custom visualizations](https://learn.microsoft.com/azure/databricks/dashboards/manage/visualizations/custom-visualizations), a public preview | The boxes of these charts show a message instead of a chart. Ask an administrator to look for the feature on the [Previews page](https://learn.microsoft.com/azure/databricks/admin/workspace-settings/manage-previews) |

In some workspaces an administrator also has to switch on "Predictive AI Functions" on the same page before `ai_top_drivers` works.

For one run only, use `databricks bundle deploy --var is_ai_enabled=false`.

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

Nobody needs access to bronze, silver or audit to read a report.

## Free Edition

Databricks Free Edition works with three differences:

| Limit | Effect |
|---|---|
| Serverless compute only reaches a list of trusted sites | `land_discharge` probably cannot call `health.data.ny.gov`. Use the steps below |
| 5 job tasks at the same time | The dimension and report tasks wait for each other. Nothing needs to change |
| A daily compute quota | If the first load uses it up, run the job again the next day. It continues where it stopped |

When Databricks cannot reach the source, download on your own computer and copy the files to the volume. The script is the same one the job uses.

```bash
pip install requests
for dataset_id in tg3i-cinn 5dtw-tffi 46xm-urtu sf4k-39ay; do
  python src/landing/land_discharge.py --landing_path landing --dataset_id $dataset_id
done

databricks bundle run job_discharge --only setup_catalog
databricks bundle run job_discharge --only setup_table
databricks fs cp -r landing dbfs:/Volumes/sparcs_dev/bronze/landing --overwrite
databricks bundle run job_discharge --only raw_discharge+
```

The four files take about 0.9 GB. Keep the `landing` folder. It holds the watermarks, so the next download only fetches what changed.

## Common changes

| I want to | Change |
|---|---|
| Add a year | Add the dataset id to `dataset_ids` in `databricks.yml` |
| Use another warehouse | `warehouse_id` in `databricks.yml` |
| Use another catalog | `catalog` under the target in `databricks.yml` |
| Change the schedule | `schedule` in `resources/job_discharge.yml` |
| Change a cleaning rule | `src/silver/clean_discharge.sql`, then [run again from bronze](doc_incremental_load.md#run-everything-again-from-bronze) |
| Change a group of payers or dispositions | `src/gold/dim_payer.sql` or `src/gold/dim_disposition.sql` |
| Add or change a measure | `src/gold/metric_discharge.yml` |
| Change the rule for a focus area | The last `CASE` in `src/report/report_facility.sql` |
| Change a decision or its next step | `src/report/report_action.sql` |
| Rename a service | `service_line` in `src/gold/dim_drg.sql` |
| Use a Socrata app token for a higher API limit | Add `session.headers["X-App-Token"] = "..."` in `create_session` in `src/landing/land_discharge.py`, and read the token from a Databricks secret. The API works without one |
| Switch the AI texts off or on | `is_ai_enabled` in `databricks.yml` |
| Change the style of the AI texts | The sentences in `ai_gen` in `src/report/report_ai_summary.sql` |
| Explain a new word to the chatbot | One row in `src/report/report_guide.sql` |
| Teach the chatbot a question | One entry under `example_question_sqls` in `resources/genie_discharge.yml` |
| Add a report | One file in `src/report`, one task in `resources/job_discharge.yml`, one row in `report_guide.sql` and one table in `resources/genie_discharge.yml` |
| Add a column to a table that exists | `ALTER TABLE ... ADD COLUMN`, then the setup, silver or gold file |

## When something fails

| Message | Meaning | What to do |
|---|---|---|
| `expected ... rows, landed ..., source may have changed` | The publisher changed the file during the download | Nothing. The task retries, and the next run starts clean |
| `source has ... rows, bronze has ...` | Bronze does not match the source after a merge | Look at `audit.log_load`. Run the job again to repeat the load |
| `Failed checks: ...` | A critical check found bad rows | Read the check in [data quality](doc_quality.md), fix the rule in silver, run again |
| `CAST_INVALID_INPUT` in `clean_discharge` | The publisher sent a value in a new format | Add a rule for it in `src/silver/clean_discharge.sql` |
| `Metastore storage root URL does not exist` in `setup_catalog` | The workspace has no default storage | Create the catalog once in Catalog Explorer with a storage location, then run the job again |
| `AI_FUNCTION...` or another error in `report_ai_summary` or `report_ai_driver` | The workspace has no AI Functions, or the model was busy | Repair the run. If it fails again, set `is_ai_enabled` to `"false"`. All other reports are complete |
| `429 Too Many Requests` | The public API limits anonymous callers | Nothing. The script waits and tries again |

## Coming from an earlier version of this project

From the version with 12 reports, run the same three commands as in the [first deployment](#first-deployment). The new tables appear by themselves.

From the very first version, the gold tables have new columns and most reports changed. Bronze and silver are the same. Remove gold once, and the next run builds it again from silver:

```sql
DROP SCHEMA sparcs_dev.gold CASCADE;
```

```bash
databricks bundle deploy --select jobs.job_discharge
databricks bundle run job_discharge
databricks bundle deploy
```

## Undo everything

```sql
DROP CATALOG sparcs_dev CASCADE;
```

```bash
databricks bundle destroy
```

Both delete everything the project created in that environment.

## Tests

`tests/test_pipeline.py` runs the real scripts, from the API reader to the reports, on a small made-up source with a local Spark. It needs Java 17 or 21 and no Databricks account. `tests/test_dashboard.py` checks the dashboard, the guide and the chatbot against each other and takes a second.

```bash
pip install -r tests/requirements.txt
pytest tests
```

| Test | Proves |
|---|---|
| `test_first_load_cleans_and_models_every_row` | Full load, cleaning rules, no column lost, star schema filled |
| `test_reports_explain_the_change_in_costs_and_list_actions` | The reasons add up to the change in costs, expected values add up to real ones, every decision is filled, the new reports hold the same total costs, and every page has an AI summary |
| `test_rerun_without_source_change_loads_nothing` | A second run changes nothing |
| `test_updates_and_inserts_load_incrementally` | Only changed and new rows are downloaded, and a new source column is accepted |
| `test_deleted_source_row_leaves_gold_and_stays_in_bronze` | A withdrawn row leaves the reports and stays traceable |
| `test_critical_check_stops_the_pipeline` | Bad data stops before gold |
| `test_every_row_of_a_page_is_full` | The boxes of the dashboard leave no gap and do not overlap |
| `test_every_custom_chart_uses_the_fields_of_its_query` | A custom chart never points at a column that is not there |
| `test_guide_explains_every_page_and_chart` | Every page and chart has a row in `report_guide` |
| `test_chatbot_knows_every_report` | Every report is connected to Genie |

The local run differs from Databricks in a few places, all in `tests/conftest.py`: it uses simple stand-ins for `ai_gen` and `ai_top_drivers`, skips the catalog and volume statements, removes key constraints, and creates the metric view without display names, formats and synonyms, because open source Spark does not support them yet.

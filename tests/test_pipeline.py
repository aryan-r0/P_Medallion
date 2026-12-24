import json

import land_discharge
import pytest
import raw_discharge
import yaml
from conftest import SOURCE_PATH, create_metric_view, run_sql_file

JOB_PATH = SOURCE_PATH.parent / "resources/job_discharge.yml"
JOB_TASKS = yaml.safe_load(JOB_PATH.read_text())["resources"]["jobs"]["job_discharge"]["tasks"]

ROW_2023 = {
    "hospital_service_area": "Capital/Adirond",
    "hospital_county": "Albany",
    "operating_certificate_number": "0101000",
    "permanent_facility_id": "000001",
    "facility_name": "Albany Medical Center Hospital",
    "age_group": "70 or Older",
    "zip_code_3_digits": "122",
    "gender": "F",
    "race": "White",
    "ethnicity": "Not Span/Hispanic",
    "length_of_stay": "120 +",
    "type_of_admission": "Emergency",
    "patient_disposition": "Cancer Center or Children's Hospital",
    "discharge_year": "2023",
    "ccsr_diagnosis_code": "INF002",
    "ccsr_diagnosis_description": "Septicemia",
    "apr_drg_code": "720",
    "apr_drg_description": "SEPTICEMIA AND DISSEMINATED INFECTIONS",
    "apr_mdc_code": "18",
    "apr_mdc_description": "INFECTIOUS AND PARASITIC DISEASES",
    "apr_severity_of_illness_code": "4",
    "apr_severity_of_illness": "Extreme",
    "apr_risk_of_mortality": "Extreme",
    "apr_medical_surgical": "Medical",
    "payment_typology_1": "Medicare",
    "emergency_department_indicator": "Y",
    "total_charges": "51,514.62",
    "total_costs": "12,000.10",
}
ROW_2024 = {
    **{name: value for name, value in ROW_2023.items() if name not in ("hospital_service_area", "zip_code_3_digits")},
    "health_service_area": "New York City",
    "hospital_county": "New York",
    "permanent_facility_id": "001464",
    "facility_name": "NEW YORK-PRESBYTERIAN HOSPITAL",
    "zip_code": "100",
    "age_group": "0-17",
    "length_of_stay": "3",
    "type_of_admission": "Newborn",
    "patient_disposition": "Home or Self Care",
    "discharge_year": "2024",
    "birth_weight": "3200",
    "total_charges": "46814",
    "total_costs": "9000.5",
}


class FakeResponse:
    def __init__(self, rows):
        self.content = json.dumps(rows).encode()

    def json(self):
        return json.loads(self.content)


class FakeSource:
    def __init__(self):
        self.rows = {"2023": {}, "2024": {}}
        self.save("2023", "row-1", ROW_2023, "T1")
        self.save("2023", "row-2", {**ROW_2023, "length_of_stay": "2"}, "T1")
        self.save("2024", "row-1", ROW_2024, "T1")
        self.save("2024", "row-2", {**ROW_2024, "birth_weight": "UNKN"}, "T1")

    def save(self, dataset_id, row_id, row, time):
        created_at = self.rows[dataset_id].get(row_id, {}).get(":created_at", time)
        system = {":id": row_id, ":created_at": created_at, ":updated_at": time, ":version": f"{row_id}-{time}"}
        self.rows[dataset_id][row_id] = {**row, **system}

    def query(self, session, dataset_id, select, where=None, order=None, limit=None):
        rows = sorted(self.rows[dataset_id].values(), key=lambda row: row[":id"])
        for clause in where.split(" and ") if where else []:
            name, operator, value = clause.replace("'", "").split(" ")
            rows = [row for row in rows if (row[name] > value if operator == ">" else row[name] <= value)]
        if select.startswith("count(*) as row_count"):
            return FakeResponse([{"row_count": str(len(rows))}])
        if select.startswith("count(*)"):
            updated_at = max(row[":updated_at"] for row in rows)
            return FakeResponse([{"source_row_count": str(len(rows)), "source_updated_at": updated_at}])
        return FakeResponse(rows[:limit])


def land(landing_path):
    for dataset_id in ("2023", "2024"):
        land_discharge.land_discharge(landing_path, dataset_id)


def load_raw(spark, landing_path):
    for manifest in raw_discharge.get_pending_manifests(spark, landing_path):
        raw_discharge.load_raw_discharge(spark, landing_path, manifest)


def run_pipeline(spark, landing_path):
    python_tasks = {
        "land_discharge": lambda: land(landing_path),
        "raw_discharge": lambda: load_raw(spark, landing_path),
        "metric_discharge": lambda: create_metric_view(spark),
    }
    finished = set()
    for task in JOB_TASKS:
        assert {parent["task_key"] for parent in task.get("depends_on", [])} <= finished
        if "sql_task" in task:
            run_sql_file(spark, task["sql_task"]["file"]["path"].removeprefix("../src/"))
        elif "condition_task" not in task:
            python_tasks[task["task_key"]]()
        finished.add(task["task_key"])


def get_load_types(spark):
    rows = spark.table("audit.log_load").orderBy("loaded_at").collect()
    return [(row.source_dataset_id, row.load_type, row.landed_row_count) for row in rows]


def count_rows(spark, table, where="true"):
    return spark.table(table).where(where).count()


@pytest.fixture
def source(spark, monkeypatch):
    for schema in ("bronze", "silver", "gold", "audit"):
        spark.sql(f"DROP SCHEMA IF EXISTS {schema} CASCADE")
    fake_source = FakeSource()
    monkeypatch.setattr(land_discharge, "query", fake_source.query)
    monkeypatch.setattr(land_discharge, "PAGE_SIZE", 1)
    return fake_source


def test_first_load_cleans_and_models_every_row(spark, source, tmp_path):
    run_pipeline(spark, str(tmp_path))

    assert sorted(get_load_types(spark)) == [("2023", "full", 2), ("2024", "full", 2)]
    clean = {(row.source_dataset_id, row.source_row_id): row for row in spark.table("silver.clean_discharge").collect()}
    capped = clean[("2023", "row-1")]
    assert (capped.hospital_service_area, capped.facility_name) == ("Capital/Adirondacks", "ALBANY MEDICAL CENTER HOSPITAL")
    assert (capped.length_of_stay, capped.is_length_of_stay_capped) == (120, True)
    assert (float(capped.total_charges), float(capped.total_costs)) == (51514.62, 12000.10)
    assert (capped.ccsr_procedure_code, capped.payment_typology_2) == ("Not Applicable", "Not Applicable")
    assert (capped.discharge_date - capped.admission_date).days == 119
    newborn = clean[("2024", "row-1")]
    assert (newborn.hospital_service_area, newborn.zip_code_3_digits, newborn.birth_weight) == ("New York City", "100", 3200)
    assert clean[("2024", "row-2")].birth_weight is None
    assert set(ROW_2023) | set(ROW_2024) <= set(spark.table("silver.clean_discharge").columns)
    assert count_rows(spark, "gold.fact_discharge") == 4


def test_reports_explain_the_change_in_costs_and_list_actions(spark, source, tmp_path):
    source.save("2024", "row-1", {**ROW_2023, "discharge_year": "2024", "patient_disposition": "Expired", "total_costs": "20000"}, "T1")
    run_pipeline(spark, str(tmp_path))

    total_costs = dict(spark.sql("SELECT discharge_year, sum(total_costs) FROM gold.fact_discharge GROUP BY ALL").collect())
    explained_change = spark.sql("SELECT sum(costs_change) FROM gold.report_cost_driver").first()[0]
    assert explained_change == pytest.approx(float(total_costs[2024] - total_costs[2023]))
    assert count_rows(spark, "gold.report_scorecard") == 20
    assert count_rows(spark, "gold.report_action") == 9
    assert count_rows(spark, "gold.report_action", "finding IS NULL OR next_step IS NULL OR action_size IS NULL") == 0
    assert count_rows(spark, "gold.report_ai_driver") > 0
    assert count_rows(spark, "gold.report_ai_summary", "size(split(summary, '[|]')) = 3") == 6
    for report in ("report_care_path", "report_patient_mix"):
        assert float(spark.sql(f"SELECT sum(total_costs) FROM gold.{report}").first()[0]) == pytest.approx(float(sum(total_costs.values())))
    benchmarked = spark.sql("SELECT sum(region_expected_costs), sum(total_costs) FROM gold.view_discharge").first()
    assert benchmarked[0] == pytest.approx(float(benchmarked[1]))


def test_rerun_without_source_change_loads_nothing(spark, source, tmp_path):
    run_pipeline(spark, str(tmp_path))
    before = spark.table("gold.fact_discharge").collect()
    run_pipeline(spark, str(tmp_path))

    assert len(get_load_types(spark)) == 2
    assert sorted(spark.table("gold.fact_discharge").collect()) == sorted(before)


def test_updates_and_inserts_load_incrementally(spark, source, tmp_path):
    run_pipeline(spark, str(tmp_path))
    source.save("2023", "row-2", {**ROW_2023, "length_of_stay": "2", "total_charges": "99.5"}, "T2")
    source.save("2023", "row-3", {**ROW_2023, "length_of_stay": "5", "new_source_column": "x"}, "T2")
    run_pipeline(spark, str(tmp_path))

    assert get_load_types(spark)[2:] == [("2023", "incremental", 2)]
    assert count_rows(spark, "gold.fact_discharge") == 5
    assert count_rows(spark, "gold.fact_discharge", "total_charges = 99.5") == 1
    assert "new_source_column" in spark.table("bronze.raw_discharge").columns


def test_deleted_source_row_leaves_gold_and_stays_in_bronze(spark, source, tmp_path):
    run_pipeline(spark, str(tmp_path))
    del source.rows["2024"]["row-2"]
    run_pipeline(spark, str(tmp_path))

    assert get_load_types(spark)[2:] == [("2024", "full", 1)]
    assert count_rows(spark, "bronze.raw_discharge", "is_deleted") == 1
    assert count_rows(spark, "gold.fact_discharge") == 3


def test_critical_check_stops_the_pipeline(spark, source, tmp_path):
    source.save("2023", "row-1", {**ROW_2023, "length_of_stay": "0"}, "T1")

    with pytest.raises(Exception, match="length_of_stay_is_between_1_and_120"):
        run_pipeline(spark, str(tmp_path))
    assert count_rows(spark, "gold.fact_discharge") == 0

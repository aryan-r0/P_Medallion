import os
import re
import sys
from pathlib import Path

import pytest
import yaml
from delta import configure_spark_with_delta_pip
from pyspark.sql import SparkSession

SOURCE_PATH = Path(__file__).parent.parent / "src"
CATALOG = "spark_catalog"

os.environ["PYSPARK_PYTHON"] = sys.executable
sys.path += [str(SOURCE_PATH / "landing"), str(SOURCE_PATH / "bronze")]


@pytest.fixture(scope="session")
def spark(tmp_path_factory):
    warehouse_path = tmp_path_factory.mktemp("warehouse")
    builder = (
        SparkSession.builder.master("local[2]")
        .config("spark.sql.extensions", "io.delta.sql.DeltaSparkSessionExtension")
        .config("spark.sql.catalog.spark_catalog", "org.apache.spark.sql.delta.catalog.DeltaCatalog")
        .config("spark.sql.sources.default", "delta")
        .config("spark.sql.warehouse.dir", str(warehouse_path))
        .config("spark.driver.extraJavaOptions", f"-Dderby.system.home={warehouse_path}")
        .config("spark.databricks.delta.snapshotPartitions", "1")
        .config("spark.sql.shuffle.partitions", "1")
        .config("spark.sql.session.timeZone", "UTC")
        .config("spark.ui.enabled", "false")
        .enableHiveSupport()
    )
    session = configure_spark_with_delta_pip(builder).getOrCreate()
    yield session
    session.stop()


def run_sql_file(spark, name):
    script = (SOURCE_PATH / name).read_text()
    script = re.sub(r",\s*CONSTRAINT .*?(?=\n\))", "", script, flags=re.DOTALL)
    for statement in filter(None, (part.strip() for part in script.split(";\n"))):
        if not re.match(r"CREATE CATALOG|CREATE VOLUME|USE CATALOG", statement):
            spark.sql(statement).collect()


def create_metric_view(spark):
    definition = yaml.safe_load((SOURCE_PATH / "gold/metric_discharge.yml").read_text().replace("{catalog}", CATALOG))
    fields = {
        kind: [{"name": field["name"], "expr": field["expr"]} for field in definition[kind]]
        for kind in ("dimensions", "measures")
    }
    local_definition = yaml.safe_dump({"version": 0.1, "source": definition["source"], **fields}, sort_keys=False)
    spark.sql("DROP VIEW IF EXISTS gold.metric_discharge")
    spark.sql(f"CREATE VIEW gold.metric_discharge WITH METRICS LANGUAGE YAML AS $$\n{local_definition}\n$$")

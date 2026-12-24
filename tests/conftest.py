import json
import os
import re
import sys
from pathlib import Path

import pytest
import yaml
from delta import configure_spark_with_delta_pip
from pyspark.sql import SparkSession
from pyspark.sql.functions import udtf
from pyspark.sql.types import ArrayType, DoubleType, StringType, StructType
from pyspark.sql.udtf import AnalyzeResult

SOURCE_PATH = Path(__file__).parent.parent / "src"
CATALOG = "spark_catalog"

os.environ["PYSPARK_PYTHON"] = sys.executable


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
    register_ai_functions(session)
    yield session
    session.stop()


@udtf
class FakeTopDrivers:
    @staticmethod
    def analyze(input, metric, is_test, dimensions, aggregation, min_support):
        schema = StructType().add("contributor", ArrayType(StringType()))
        for name in ("metric_control", "metric_test", "change", "relative_change", "support"):
            schema = schema.add(name, DoubleType())
        return AnalyzeResult(schema, withSinglePartition=True)

    def __init__(self):
        self.totals = {}

    def eval(self, input, metric, is_test, dimensions, aggregation, min_support):
        for segment in ["all", *(f"{name}={input[name]}" for name in dimensions)]:
            total = self.totals.setdefault(segment, [0.0, 0.0, 0])
            total[int(input[is_test])] += input[metric]
            total[2] += 1

    def terminate(self):
        for segment, (control, test, count) in self.totals.items():
            relative_change = (test - control) / control if control else None
            yield [segment], control, test, test - control, relative_change, count / self.totals["all"][2]


def register_ai_functions(spark):
    spark.udtf.register("ai_top_drivers", FakeTopDrivers)
    spark.udf.register("ai_gen", lambda prompt: "Costs rose. | It matters. | Check the gap.")


def read_notebook(name):
    cells = json.loads((SOURCE_PATH / f"{name}.ipynb").read_text())["cells"]
    return ["".join(cell["source"]) for cell in cells]


class NotebookExit(Exception):
    pass


class FakeUtilities:
    def __init__(self, parameters):
        self.values = dict(parameters)
        self.widgets = self.notebook = self

    def text(self, name, default):
        self.values.setdefault(name, default)

    def get(self, name):
        return self.values[name]

    def exit(self, message):
        raise NotebookExit(message)


class LocalSpark:
    def __init__(self, spark):
        self.spark = spark

    def __getattr__(self, name):
        return getattr(self.spark, name)

    def sql(self, statement, args=None):
        if re.match(r"CREATE CATALOG|CREATE VOLUME|USE CATALOG", statement):
            return None
        if "WITH METRICS" in statement:
            return create_metric_view(self.spark, statement.split("$$")[1])
        return self.spark.sql(re.sub(r",\s*CONSTRAINT .*?(?=\n\))", "", statement, flags=re.DOTALL))


def create_metric_view(spark, definition):
    definition = yaml.safe_load(definition)
    fields = {
        kind: [{"name": field["name"], "expr": field["expr"]} for field in definition[kind]]
        for kind in ("dimensions", "measures")
    }
    local_definition = yaml.safe_dump({"version": 0.1, "source": definition["source"], **fields}, sort_keys=False)
    spark.sql("DROP VIEW IF EXISTS gold.metric_discharge")
    spark.sql(f"CREATE VIEW gold.metric_discharge WITH METRICS LANGUAGE YAML AS $$\n{local_definition}\n$$")


def run_notebook(spark, name, parameters, replacements):
    local_spark = LocalSpark(spark)
    variables = {"spark": local_spark, "dbutils": FakeUtilities({"catalog": CATALOG, **parameters})}
    for source in read_notebook(name):
        if source.startswith("%sql\n"):
            for statement in filter(None, (part.strip() for part in source.removeprefix("%sql\n").split(";\n"))):
                result = local_spark.sql(statement)
                if result is not None:
                    result.collect()
            continue
        try:
            exec(source, variables)
        except NotebookExit:
            return
        variables.update(replacements)

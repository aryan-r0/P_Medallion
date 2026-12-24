import argparse
import json
from pathlib import Path

from pyspark.sql import SparkSession
from pyspark.sql.functions import col, current_timestamp, lit

METADATA_COLUMNS = {
    ":id": "source_row_id",
    ":version": "source_row_version",
    ":created_at": "source_created_at",
    ":updated_at": "source_updated_at",
}

MERGE_LOAD = """
MERGE WITH SCHEMA EVOLUTION INTO bronze.raw_discharge AS target
USING source_discharge AS source
ON target.source_dataset_id = source.source_dataset_id
  AND target.source_row_id = source.source_row_id
WHEN MATCHED AND (target.source_row_version <> source.source_row_version OR target.is_deleted) THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *
"""

DELETE_MISSING = """
WHEN NOT MATCHED BY SOURCE AND target.source_dataset_id = '{source_dataset_id}' AND NOT target.is_deleted
  THEN UPDATE SET is_deleted = true, load_id = '{load_id}', bronze_loaded_at = current_timestamp()
"""


def get_pending_manifests(spark, landing_path):
    loaded = {(row.source_dataset_id, row.load_id) for row in spark.table("audit.log_load").collect()}
    manifests = [json.loads(path.read_text()) for path in Path(landing_path).glob("*/*/manifest.json")]
    pending = [manifest for manifest in manifests if (manifest["source_dataset_id"], manifest["load_id"]) not in loaded]
    return sorted(pending, key=lambda manifest: manifest["load_id"])


def read_load(spark, landing_path, manifest):
    load_path = f"{landing_path}/{manifest['source_dataset_id']}/{manifest['load_id']}/*.json.gz"
    rows = spark.read.json(load_path, multiLine=True, primitivesAsString=True).withColumnsRenamed(METADATA_COLUMNS)
    rows = rows.withColumns(
        {
            "source_dataset_id": lit(manifest["source_dataset_id"]),
            "load_id": lit(manifest["load_id"]),
            "is_deleted": lit(False),
            "bronze_loaded_at": current_timestamp(),
        }
    )
    return spark.table("bronze.raw_discharge").limit(0).unionByName(rows, allowMissingColumns=True)


def load_raw_discharge(spark, landing_path, manifest):
    if manifest["landed_row_count"] > 0:
        read_load(spark, landing_path, manifest).createOrReplaceTempView("source_discharge")
        delete_missing = DELETE_MISSING.format(**manifest) if manifest["load_type"] == "full" else ""
        spark.sql(MERGE_LOAD + delete_missing)

    active_row_count = (
        spark.table("bronze.raw_discharge")
        .where((col("source_dataset_id") == manifest["source_dataset_id"]) & ~col("is_deleted"))
        .count()
    )
    if active_row_count != manifest["source_row_count"]:
        raise RuntimeError(f"{manifest['source_dataset_id']}: source has {manifest['source_row_count']} rows, bronze has {active_row_count}")

    spark.createDataFrame([manifest]).withColumns(
        {"source_updated_at": col("source_updated_at").cast("timestamp"), "loaded_at": current_timestamp()}
    ).write.mode("append").saveAsTable("audit.log_load")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--catalog", required=True)
    parser.add_argument("--landing_path", required=True)
    arguments = parser.parse_args()

    spark = SparkSession.builder.getOrCreate()
    spark.catalog.setCurrentCatalog(arguments.catalog)
    for manifest in get_pending_manifests(spark, arguments.landing_path):
        load_raw_discharge(spark, arguments.landing_path, manifest)
        print(f"{manifest['source_dataset_id']}: loaded {manifest['load_id']} as {manifest['load_type']}")

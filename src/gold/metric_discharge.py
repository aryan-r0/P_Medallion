import argparse
from pathlib import Path

from pyspark.sql import SparkSession

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--catalog", required=True)
    parser.add_argument("--definition_path", required=True)
    arguments = parser.parse_args()

    spark = SparkSession.builder.getOrCreate()
    spark.catalog.setCurrentCatalog(arguments.catalog)
    definition = Path(arguments.definition_path).read_text().replace("{catalog}", arguments.catalog)
    spark.sql(f"CREATE OR REPLACE VIEW gold.metric_discharge WITH METRICS LANGUAGE YAML AS $$\n{definition}\n$$")

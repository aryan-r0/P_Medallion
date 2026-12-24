import argparse
import gzip
import json
from datetime import datetime, timezone
from pathlib import Path

import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

BASE_URL = "https://health.data.ny.gov/resource"
PAGE_SIZE = 50000


def create_session():
    retry = Retry(total=6, backoff_factor=2, status_forcelist=[429, 500, 502, 503, 504])
    session = requests.Session()
    session.mount("https://", HTTPAdapter(max_retries=retry))
    return session


def query(session, dataset_id, **clauses):
    params = {f"${name}": value for name, value in clauses.items()}
    response = session.get(f"{BASE_URL}/{dataset_id}.json", params=params, timeout=300)
    response.raise_for_status()
    return response


def get_source_state(session, dataset_id):
    select = "count(*) as source_row_count, max(:updated_at) as source_updated_at"
    state = query(session, dataset_id, select=select).json()[0]
    return {
        "source_row_count": int(state["source_row_count"]),
        "source_updated_at": state["source_updated_at"],
    }


def count_rows(session, dataset_id, where):
    return int(query(session, dataset_id, select="count(*) as row_count", where=where).json()[0]["row_count"])


def get_last_load(dataset_path):
    manifests = sorted(dataset_path.glob("*/manifest.json"))
    return json.loads(manifests[-1].read_text()) if manifests else None


def plan_load(session, dataset_id, source_state, last_load):
    if last_load is None:
        return "full", None, source_state["source_row_count"]
    if all(last_load[name] == value for name, value in source_state.items()):
        return "skip", None, 0
    watermark = last_load["source_updated_at"]
    kept_row_count = count_rows(session, dataset_id, f":created_at <= '{watermark}'")
    if kept_row_count < last_load["source_row_count"]:
        return "full", None, source_state["source_row_count"]
    changed = f":updated_at > '{watermark}'"
    return "incremental", changed, count_rows(session, dataset_id, changed)


def land_pages(session, dataset_id, load_path, where):
    landed_row_count = 0
    last_row_id = None
    page = 0
    while True:
        after_last_row = f":id > '{last_row_id}'" if last_row_id else None
        clauses = {
            "select": "*, :id, :created_at, :updated_at, :version",
            "order": ":id",
            "limit": PAGE_SIZE,
        }
        filters = [clause for clause in (where, after_last_row) if clause]
        if filters:
            clauses["where"] = " and ".join(filters)
        response = query(session, dataset_id, **clauses)
        rows = response.json()
        if not rows:
            return landed_row_count
        (load_path / f"part_{page:05d}.json.gz").write_bytes(gzip.compress(response.content))
        landed_row_count += len(rows)
        last_row_id = rows[-1][":id"]
        page += 1


def land_discharge(landing_path, dataset_id):
    session = create_session()
    dataset_path = Path(landing_path) / dataset_id
    source_state = get_source_state(session, dataset_id)
    load_type, where, expected_row_count = plan_load(session, dataset_id, source_state, get_last_load(dataset_path))
    if load_type == "skip":
        print(f"{dataset_id}: no change at source")
        return

    load_id = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    load_path = dataset_path / load_id
    load_path.mkdir(parents=True)
    landed_row_count = land_pages(session, dataset_id, load_path, where)

    if landed_row_count != expected_row_count or get_source_state(session, dataset_id) != source_state:
        raise RuntimeError(f"{dataset_id}: expected {expected_row_count} rows, landed {landed_row_count}, source may have changed")

    manifest = {
        "source_dataset_id": dataset_id,
        "load_id": load_id,
        "load_type": load_type,
        "landed_row_count": landed_row_count,
        **source_state,
    }
    (load_path / "manifest.json").write_text(json.dumps(manifest, indent=2))
    print(json.dumps(manifest))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--landing_path", required=True)
    parser.add_argument("--dataset_id", required=True)
    arguments = parser.parse_args()
    land_discharge(arguments.landing_path, arguments.dataset_id)

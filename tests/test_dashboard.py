import json
import re

import yaml
from conftest import SOURCE_PATH, read_notebook

DASHBOARD = json.loads((SOURCE_PATH / "dashboard_discharge.lvdash.json").read_text())
PAGES = [page for page in DASHBOARD["pages"] if page["pageType"] == "PAGE_TYPE_CANVAS"]
WIDGETS = [item["widget"] for page in PAGES for item in page["layout"]]
GOLD = read_notebook("gold_discharge")
GUIDE = next(source for source in GOLD if "gold.report_guide" in source)
GENIE = yaml.safe_load((SOURCE_PATH.parent / "resources/genie_discharge.yml").read_text())["resources"]["genie_spaces"]


def test_every_row_of_a_page_is_full():
    for page in PAGES:
        rows = {}
        for item in page["layout"]:
            position = item["position"]
            rows.setdefault(position["y"], []).append((position["height"], position["width"]))
        end = 0
        for start, sizes in sorted(rows.items()):
            assert start == end
            assert len({height for height, _ in sizes}) == 1
            assert sum(width for _, width in sizes) == 12
            end = start + sizes[0][0]


def test_every_custom_chart_uses_the_fields_of_its_query():
    datasets = {dataset["name"] for dataset in DASHBOARD["datasets"]}
    for widget in WIDGETS:
        for query in widget.get("queries", []):
            assert query["query"]["datasetName"] in datasets
        if widget.get("spec", {}).get("widgetType") == "custom-vega-viz":
            fields = [field["name"] for field in widget["queries"][0]["query"]["fields"]]
            assert fields == [field["fieldName"] for field in widget["spec"]["encodings"]["fields"]]
            chart = json.loads(widget["spec"]["jsonSpec"]["spec"])
            assert chart["data"] == {"name": "databricks_query"}


def test_guide_explains_every_page_and_chart():
    for page in PAGES:
        assert f"('Page', '{page['displayName']}'" in GUIDE
    for widget in WIDGETS:
        spec = widget.get("spec", {"widgetType": "text"})
        if spec["widgetType"] not in ("text", "counter") and spec["frame"]["title"] != "AI summary":
            assert f"('Chart', '{spec['frame']['title']}'" in GUIDE


def test_chatbot_knows_every_report():
    assert DASHBOARD["uiSettings"]["genieSpace"]["overrideId"] == "${resources.genie_spaces.genie_discharge.id}"
    tables = [table["identifier"] for table in GENIE["genie_discharge"]["serialized_space"]["data_sources"]["tables"]]
    reports = sorted(set(re.findall(r"CREATE .*gold\.(report_\w+)", "\n".join(GOLD))))
    assert len(reports) == 17
    assert tables == [f"${{var.catalog}}.gold.{report}" for report in reports]

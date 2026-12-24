import base64
import json
import sys
from types import ModuleType, SimpleNamespace
from unittest.mock import MagicMock

import pytest
from conftest import SOURCE_PATH, read_notebook

FOLDER = "/Workspace/Users/user/P_Medallion"
DASHBOARD_PATH = f"{FOLDER}/Hospital Discharge Dashboard.lvdash.json"
LAYERS = ["bronze_discharge", "silver_discharge", "gold_discharge"]
PARAMETERS = {name: read_notebook(name)[0] for name in LAYERS}
RUN = read_notebook("run_discharge")


class FakeWorkspace:
    def __init__(self):
        self.genie_spaces = {}
        self.files = {}
        self.published = []
        self.api_client = self.workspace = self.lakeview = self
        self.warehouses = SimpleNamespace(list=lambda: iter([SimpleNamespace(id="warehouse")]))

    def do(self, method, path, query=None, body=None):
        if method == "GET":
            return {"spaces": [{"space_id": key, "title": space["title"]} for key, space in self.genie_spaces.items()]}
        space_id = f"genie-{len(self.genie_spaces) + 1}"
        self.genie_spaces[space_id] = body
        return {"space_id": space_id}

    def import_(self, path, content, format):
        assert format == "AUTO" and path not in self.files
        self.files[path] = json.loads(base64.b64decode(content))

    def get_status(self, path):
        if path not in self.files:
            raise LookupError(path)
        return SimpleNamespace(resource_id=f"id of {path}")

    def publish(self, dashboard_id, warehouse_id):
        self.published.append((dashboard_id, warehouse_id))


@pytest.fixture
def workspace(monkeypatch):
    workspace = FakeWorkspace()
    for name in ("", ".sdk", ".sdk.errors", ".sdk.service", ".sdk.service.workspace"):
        monkeypatch.setitem(sys.modules, f"databricks{name}", ModuleType(f"databricks{name}"))
    sys.modules["databricks.sdk.errors"].NotFound = LookupError
    sys.modules["databricks.sdk"].WorkspaceClient = lambda: workspace
    sys.modules["databricks.sdk.service.workspace"].ImportFormat = SimpleNamespace(AUTO="AUTO")
    monkeypatch.setattr("pathlib.Path.read_text", read_workspace_file)
    return workspace


def read_workspace_file(path):
    assert str(path.parent) == FOLDER
    with open(SOURCE_PATH / path.name) as file:
        return file.read()


def run_all(failures=(), **parameters):
    values = {"catalog": "sparcs_test", "is_landing_enabled": "true", "is_ai_enabled": "true", **parameters}
    runs = []

    def run(name, timeout, arguments):
        runs.append((name, arguments))
        if len(runs) in failures:
            raise RuntimeError(f"{name} failed")

    utilities = MagicMock()
    utilities.widgets.get = values.get
    utilities.notebook.run = run
    context = utilities.notebook.entry_point.getDbutils().notebook().getContext()
    context.notebookPath().get.return_value = f"{FOLDER.removeprefix('/Workspace')}/run_discharge"
    variables = {"dbutils": utilities}
    for source in RUN:
        exec(source, variables)
    return runs


def test_run_all_creates_everything_once(workspace):
    runs = run_all()
    run_all()

    assert [name for name, _ in runs] == LAYERS
    for name, arguments in runs:
        assert all(f'widgets.text("{argument}"' in PARAMETERS[name] for argument in arguments)
    assert [space["title"] for space in workspace.genie_spaces.values()] == ["Hospital Discharge Assistant"]
    assert "sparcs_test.gold.report_action" in workspace.genie_spaces["genie-1"]["serialized_space"]
    dashboard = workspace.files[DASHBOARD_PATH]
    assert dashboard["uiSettings"]["genieSpace"]["overrideId"] == "genie-1"
    assert "sparcs_dev" not in json.dumps(dashboard)
    assert workspace.published == [(f"id of {DASHBOARD_PATH}", "warehouse")]


def test_run_all_continues_without_ai(workspace):
    workspace.do = MagicMock(side_effect=RuntimeError("Genie is off"))
    runs = run_all(failures=[3])

    assert [arguments.get("is_ai_enabled") for _, arguments in runs] == [None, None, "true", "false"]
    assert "overrideId" not in workspace.files[DASHBOARD_PATH]["uiSettings"]["genieSpace"]
    assert len(workspace.published) == 1


def test_run_all_stops_when_gold_fails_twice(workspace):
    with pytest.raises(RuntimeError, match="gold_discharge failed"):
        run_all(failures=[3, 4])
    assert not workspace.files

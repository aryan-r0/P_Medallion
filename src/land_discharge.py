import json
from concurrent.futures import ThreadPoolExecutor

cells = json.load(open("src/bronze_discharge.ipynb"))["cells"]
exec(next(code for cell in cells if "def land_discharge" in (code := "".join(cell["source"]))))
LANDING_PATH = "landing"

with ThreadPoolExecutor() as executor:
    list(executor.map(land_discharge, DATASET_IDS))

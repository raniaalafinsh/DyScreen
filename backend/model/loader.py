"""Loads the reused Hebrew checkpoint once and adapts its legacy pooling layer."""
import json
import tempfile
from functools import lru_cache
from pathlib import Path
from zipfile import ZipFile


@lru_cache(maxsize=1)
def load_model():
    from tensorflow.keras.models import load_model as load_keras_model

    from .Model_V3 import ColumnPool

    # The checkpoint predates the supplied ColumnPool layer and stores the same
    # axis-1 mean as Python bytecode. Substitute the explicit layer before loading.
    with tempfile.TemporaryDirectory(prefix="dyscreen-model-") as directory:
        compatible = Path(directory, "model.keras")
        with ZipFile(Path(__file__).with_name("final_model.keras")) as source:
            config = json.loads(source.read("config.json"))
            pool = next(
                layer for layer in config["config"]["layers"]
                if layer["name"] == "column_pool"
            )
            if pool["class_name"] == "Lambda":
                pool["class_name"] = "ColumnPool"
                pool["module"] = None
                pool["registered_name"] = "ColumnPool"
                del pool["config"]["function"]
                del pool["config"]["arguments"]
                for node in pool["inbound_nodes"]:
                    node["kwargs"].pop("mask", None)
            with ZipFile(compatible, "w") as target:
                for name in source.namelist():
                    content = json.dumps(config) if name == "config.json" else source.read(name)
                    target.writestr(name, content)
        return load_keras_model(
            compatible,
            custom_objects={"ColumnPool": ColumnPool},
            compile=False,
        )


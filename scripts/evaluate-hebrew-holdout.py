"""Evaluate fixed Hebrew checkpoints on the reserved writer-disjoint split."""
import argparse
import csv
import io
import json
from pathlib import Path
from zipfile import ZipFile

import numpy as np
from PIL import Image
from tensorflow import keras


def load_heldout(dataset, split_path):
    split = json.loads(split_path.read_text(encoding="utf-8-sig"))
    with ZipFile(dataset) as archive:
        manifest, = [name for name in archive.namelist() if name.endswith("/labels.csv")]
        directory = manifest.rsplit("/", 1)[0]
        rows = list(csv.DictReader(io.StringIO(archive.read(manifest).decode("utf-8-sig"))))
        by_id = {row["sample_id"]: row for row in rows}
        heldout = split["test"]
        assert len(by_id) == len(rows) and len(heldout) == len(set(heldout)) == 22
        development = set()
        for partition in [split["final"], *split["folds"]]:
            for names in partition.values():
                if isinstance(names, list):
                    development.update(names)
        heldout_writers = {by_id[key]["participant_id"] for key in heldout}
        assert all(heldout_writers) and not heldout_writers.intersection(
            by_id[key]["participant_id"] for key in development
        )
        assert development.union(heldout) == set(by_id)

        images, labels = [], []
        for key in heldout:
            row = by_id[key]
            with Image.open(io.BytesIO(archive.read(directory + "/" + row["image_224"]))) as image:
                assert image.size == (224, 224)
                images.append(np.asarray(image.convert("RGB")))
            labels.append(int(row["label"]))
    assert set(labels) == {0, 1}
    return np.stack(images).astype(np.float32) / 127.5 - 1, np.asarray(labels)


def evaluate(model_path, cutoff, images, labels):
    model = keras.models.load_model(model_path, compile=False)
    scores = model.predict(images, batch_size=4, verbose=0).reshape(-1)
    assert scores.shape == labels.shape and np.all(np.isfinite(scores))
    assert np.all((scores >= 0) & (scores <= 1))
    positive = labels == 1
    flagged = scores >= cutoff
    tp = int(np.count_nonzero(positive & flagged))
    fp = int(np.count_nonzero(~positive & flagged))
    fn = int(np.count_nonzero(positive & ~flagged))
    tn = int(np.count_nonzero(~positive & ~flagged))
    differences = scores[positive, None] - scores[None, ~positive]
    return {
        "checkpoint": model_path.name,
        "cutoff": cutoff,
        "roc_auc": float(np.mean((differences > 0) + 0.5 * (differences == 0))),
        "accuracy": (tp + tn) / len(labels),
        "recall": tp / (tp + fn),
        "precision": tp / (tp + fp) if tp + fp else None,
        "specificity": tn / (tn + fp),
        "f1": 2 * tp / (2 * tp + fp + fn),
        "tp": tp, "fp": fp, "tn": tn, "fn": fn,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dataset", type=Path)
    parser.add_argument("splits", type=Path)
    parser.add_argument("--model", nargs=2, metavar=("KERAS_PATH", "FROZEN_CUTOFF"),
                        action="append", required=True)
    args = parser.parse_args()
    images, labels = load_heldout(args.dataset, args.splits)
    models = [(Path(path), float(cutoff)) for path, cutoff in args.model]
    if any(not 0 < cutoff < 1 for _, cutoff in models):
        parser.error("Every frozen cutoff must be between 0 and 1.")
    print(json.dumps({
        "pages": len(labels),
        "positive": int(labels.sum()),
        "negative": int((labels == 0).sum()),
        "results": [evaluate(path, cutoff, images, labels) for path, cutoff in models],
    }, indent=2))


if __name__ == "__main__":
    main()

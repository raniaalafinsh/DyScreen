"""Runs the handwriting model, metrics, and regional occlusion explanation."""
import base64
import math
from pathlib import Path
from threading import Lock

from ..model.bilstm_loader import CLASSIFICATION_CUTOFF, load_model

model_lock = Lock()


def encode_image(path):
    return base64.b64encode(path.read_bytes()).decode("ascii")


def score_and_heatmap(batch, model):
    import numpy as np

    scores, original_logits = model(batch, training=False)
    original_logit = float(original_logits[0, 0])
    image = batch[0]
    rows = np.array_split(np.arange(image.shape[0]), 7)
    columns = np.array_split(np.arange(image.shape[1]), 7)
    heatmap = np.zeros((len(rows), len(columns)), dtype=np.float32)
    regions = []
    for row, ys in enumerate(rows):
        for column, xs in enumerate(columns):
            block = (slice(ys[0], ys[-1] + 1), slice(xs[0], xs[-1] + 1))
            # In the trained model's inverted frame, -1 is blank paper.
            if np.any(image[block][..., 0] > 0):
                regions.append((row, column, block))

    for start in range(0, len(regions), 8):
        chunk = regions[start:start + 8]
        masked = np.repeat(batch, len(chunk), axis=0)
        for index, (_, _, block) in enumerate(chunk):
            masked[index][block] = -1
        _, masked_logits = model(masked, training=False)
        drops = original_logit - masked_logits.numpy()[:, 0]
        for (row, column, _), drop in zip(chunk, drops):
            if np.isfinite(drop) and drop > 0.001:
                heatmap[row, column] = drop

    peak = heatmap.max()
    if peak > 0:
        heatmap /= peak
    return float(scores[0, 0]), heatmap


def analyze_image(source, temp):
    from ..model.features import extractions
    from ..model.heatmaps import save_handwriting_heatmap
    from ..model.preprocessing import PreprocConfig, preprocess_steps, to_model_input

    cfg = PreprocConfig()
    steps = preprocess_steps(source, cfg)
    batch = to_model_input(steps["final_u8"])[None, ...]
    with model_lock:
        score, attention = score_and_heatmap(batch, load_model())
    if not math.isfinite(score) or not 0 <= score <= 1:
        raise ValueError("Unexpected model output")

    annotated = Path(temp, "annotated.png")
    _, lines, below, above, gaps, large_gaps, words, _ = extractions(
        str(source), output_path=str(annotated)
    )
    heatmap = Path(temp, "heatmap.png")
    save_handwriting_heatmap(str(source), attention, steps, cfg, str(heatmap))

    return {
        "model_score": score,
        "classification_cutoff": CLASSIFICATION_CUTOFF,
        "metrics": {
            "lines": len(lines),
            "words": int(words),
            "above_baseline": int(above),
            "below_baseline": int(below),
            "word_gaps": int(gaps),
            "large_gaps": int(large_gaps),
        },
        "annotated_image": encode_image(annotated),
        "heatmap_image": encode_image(heatmap),
    }

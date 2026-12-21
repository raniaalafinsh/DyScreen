import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

import numpy as np

from backend.model.features import (
    calculate_word_spaces, detect_word_boxes, get_horizontal_projection, handwriting_mask, merge_close_lines,
)
from backend.model.preprocessing import (
    PreprocConfig, ink_bbox, padded_bounds, preprocess_steps, to_model_input,
)
from backend.services.analysis import score_and_heatmap


class PreprocessingTests(unittest.TestCase):
    def test_dark_stroke_is_inverted_and_fits_model_input(self):
        gray = np.full((120, 240), 255, np.uint8)
        gray[46:74, 85:160] = 15
        cfg = PreprocConfig(remove_ruled_lines=False)
        stages = preprocess_steps(gray, cfg)
        result = to_model_input(stages["final_u8"])
        self.assertEqual(result.shape, (224, 224, 3))
        self.assertEqual(result.dtype, np.float32)
        self.assertEqual(float(result.min()), -1)
        self.assertEqual(float(result.max()), 1)
        np.testing.assert_array_equal(result[..., 0], result[..., 2])

    def test_blank_paper_never_creates_an_ink_box(self):
        stages = preprocess_steps(np.full((70, 160), 255, np.uint8))
        self.assertIsNone(ink_bbox(stages["closing"], PreprocConfig()))
        self.assertTrue(np.all(stages["final_u8"] == 0))

    def test_letterboxing_preserves_aspect_in_both_orientations(self):
        self.assertEqual(padded_bounds((60, 120), 224), (0, 56, 224, 168))
        self.assertEqual(padded_bounds((120, 60), 224), (56, 0, 168, 224))
        self.assertEqual(padded_bounds((1, 1000), 224), (0, 111, 224, 112))


class FeatureTests(unittest.TestCase):
    def test_page_frame_and_ruled_lines_are_excluded_from_word_boxes(self):
        import cv2

        gray = np.full((320, 480), 255, np.uint8)
        cv2.polylines(gray, [np.array([(18, 24), (461, 12), (463, 299), (20, 308)])], True, 0, 2)
        cv2.line(gray, (22, 105), (459, 105), 0, 1)
        for x in (120, 230, 340):
            gray[66:85, x:x + 24] = 0
        self.assertEqual(detect_word_boxes(gray, handwriting_mask(gray)), [
            (120, 66, 24, 19), (230, 66, 24, 19), (340, 66, 24, 19),
        ])
        gray[66:85, 230:254] = 255
        gray[66:85, 155:179] = 0
        gray[270:289, 205:229] = 0
        with TemporaryDirectory() as temp:
            feature_map = str(Path(temp, "features.png"))
            _, baselines, _, _, _, large_gaps, words, _ = get_horizontal_projection(
                "", str(Path(temp, "annotated.png")), gray=gray, feature_map_path=feature_map,
            )
            rendered = cv2.imread(feature_map)
        self.assertEqual(baselines, [84])
        self.assertEqual(words, 3)
        self.assertEqual(large_gaps, 1)
        self.assertGreater(int(rendered[75, 250, 2]), int(rendered[75, 250, 0]))
        self.assertEqual(len(set(rendered[280, 215])), 1)

    def test_word_gaps_do_not_cross_lines_or_count_overlap(self):
        boxes = [(40, 10, 20, 10), (0, 10, 30, 10),
                 (0, 80, 20, 10), (15, 80, 20, 10)]
        self.assertEqual([g["gap"] for g in calculate_word_spaces(boxes)], [10])

    def test_close_lines_merge_and_empty_input_is_valid(self):
        self.assertEqual(merge_close_lines([], min_distance=10), [])
        self.assertEqual(merge_close_lines([60, 10, 14], min_distance=10), [12, 60])


class ExplanationTests(unittest.TestCase):
    def test_masking_only_highlights_regions_that_raise_original_score(self):
        class Tensor(np.ndarray):
            def numpy(self):
                return np.asarray(self)

        def toy_model(batch, training=False):
            logits = (batch[:, 0, 0, 0] - 2 * batch[:, 6, 6, 0]).reshape(-1, 1)
            return (1 / (1 + np.exp(-logits))), logits.view(Tensor)

        batch = np.full((1, 7, 7, 3), -1, dtype=np.float32)
        batch[0, 0, 0] = batch[0, 6, 6] = 1
        score, heatmap = score_and_heatmap(batch, toy_model)
        self.assertAlmostEqual(score, 1 / (1 + np.exp(1)), places=6)
        self.assertEqual(heatmap[0, 0], 1)
        self.assertEqual(np.count_nonzero(heatmap), 1)
        self.assertEqual(heatmap[6, 6], 0)

        handwriting = np.zeros((7, 7), dtype=bool)
        handwriting[6, 6] = True
        unchanged_score, cleaned = score_and_heatmap(batch, toy_model, handwriting)
        self.assertEqual(unchanged_score, score)
        self.assertEqual(np.count_nonzero(cleaned), 0)

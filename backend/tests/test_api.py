import base64
from io import BytesIO
from pathlib import Path
from unittest.mock import patch

from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import SimpleTestCase
from PIL import Image, ImageDraw

from backend.model.bilstm_loader import CLASSIFICATION_CUTOFF
from backend.tests.fixtures import sample_image


class AnalysisApiTests(SimpleTestCase):
    path = "/api/analyze/"

    def upload(self, data=None, name="sample.png", mime="image/png"):
        return SimpleUploadedFile(name, sample_image() if data is None else data,
                                  content_type=mime)

    def test_health_and_wrong_method(self):
        self.assertEqual(self.client.get("/api/health/").json()["status"], "ok")
        response = self.client.get(self.path)
        self.assertEqual(response.status_code, 405)
        self.assertEqual(response.json()["error"], "method_not_allowed")

    def test_disabled_and_unknown_languages(self):
        for language, status, error in (
            ("ar", 422, "arabic_model_not_available"),
            ("en", 400, "invalid_language"),
        ):
            with self.subTest(language=language):
                response = self.client.post(self.path, {"language": language, "photo": self.upload()})
                self.assertEqual(response.status_code, status)
                self.assertEqual(response.json()["error"], error)

    def test_empty_missing_and_oversized_uploads(self):
        for fields in ({}, {"photo": self.upload(b"")},
                       {"photo": self.upload(b"a" * (10 * 1024 * 1024 + 1))}):
            with self.subTest(fields=tuple(fields)):
                response = self.client.post(self.path, fields)
                self.assertEqual(response.status_code, 400)
                self.assertEqual(response.json()["error"], "invalid_size")

    def test_corrupt_and_disguised_uploads(self):
        for data in (b"not an image", sample_image("GIF")):
            with self.subTest(length=len(data)):
                response = self.client.post(self.path, {"photo": self.upload(data)})
                self.assertEqual(response.status_code, 400)
                self.assertEqual(response.json()["error"], "invalid_photo")

    def test_blank_and_non_text_images_are_rejected_before_inference(self):
        blank = Image.new("RGB", (480, 320), "white")
        ruled = blank.copy()
        for y in (60, 120, 180, 240):
            ImageDraw.Draw(ruled).line((20, y, 460, y), fill="black", width=2)
        drawing = blank.copy()
        ImageDraw.Draw(drawing).ellipse((145, 80, 330, 255), fill="black")

        sparse_marks = blank.copy()
        draw = ImageDraw.Draw(sparse_marks)
        for y in (95, 200):
            for x in (90, 185, 280, 375):
                draw.rectangle((x, y, x + 22, y + 16), fill="black")

        with patch("backend.services.analysis.load_gradcam_models") as load:
            for label, image in (("blank", blank), ("ruled", ruled), ("drawing", drawing), ("sparse", sparse_marks)):
                with self.subTest(image=label), BytesIO() as output:
                    image.save(output, format="PNG")
                    response = self.client.post(self.path, {"photo": self.upload(output.getvalue())})
                    self.assertEqual(response.status_code, 422)
                    self.assertEqual(response.json(), {"error": "insufficient_handwriting"})
        load.assert_not_called()

    def test_rejects_image_over_pixel_limit(self):
        with BytesIO() as output:
            Image.new("1", (5000, 4001)).save(output, format="PNG")
            response = self.client.post(self.path, {"photo": self.upload(output.getvalue())})
        self.assertEqual(response.status_code, 400)
        self.assertEqual(response.json()["error"], "invalid_photo")

    def test_cors_origin_rules(self):
        response = self.client.post(self.path, {}, HTTP_ORIGIN="https://example.com")
        self.assertEqual(response.status_code, 403)
        self.assertNotIn("Access-Control-Allow-Origin", response)
        response = self.client.post(self.path, {}, HTTP_ORIGIN="http://localhost:9300")
        self.assertEqual(response["Access-Control-Allow-Origin"], "http://localhost:9300")
        self.assertEqual(response["Cache-Control"], "no-store")

    def test_jpeg_normalization_and_temporary_cleanup(self):
        seen = {}

        def mock_analysis(source, temp):
            seen["path"] = Path(temp)
            with Image.open(source) as image:
                self.assertEqual((image.format, image.mode), ("PNG", "RGB"))
            return {"model_score": 0.25}

        with patch("backend.views.analyze_image", side_effect=mock_analysis) as run:
            response = self.client.post(self.path, {
                "photo": self.upload(sample_image("JPEG"), "sample.jpg", "image/jpeg"),
            })
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()["model_score"], 0.25)
        run.assert_called_once()
        self.assertFalse(seen["path"].exists())

    def test_inference_failure_returns_safe_error_and_cleans_up(self):
        seen = {}

        def fail(source, temp):
            seen["path"] = Path(temp)
            raise RuntimeError("internal traceback details")

        with patch("backend.views.analyze_image", side_effect=fail), self.assertLogs("backend.views", "ERROR"):
            response = self.client.post(self.path, {"photo": self.upload()})
        self.assertEqual(response.status_code, 500)
        self.assertEqual(response.json(), {"error": "analysis_failed"})
        self.assertFalse(seen["path"].exists())

    def test_real_hebrew_checkpoint_returns_score_metrics_and_both_images(self):
        import numpy as np

        from backend.model.bilstm_loader import load_gradcam_models, load_model
        from backend.model.preprocessing import preprocess_steps, to_model_input

        with Image.open(BytesIO(sample_image())) as image:
            steps = preprocess_steps(np.asarray(image.convert("L")))
        batch = to_model_input(steps["final_u8"])[None, ...]
        encoder, explanation_head = load_gradcam_models()
        spatial = encoder(batch, training=False)
        self.assertEqual(tuple(spatial.shape[1:3]), (14, 14))
        direct_score, _ = load_model()(batch, training=False)
        explanation_score, _ = explanation_head(spatial, training=False)
        self.assertAlmostEqual(float(direct_score[0, 0]), float(explanation_score[0, 0]), places=5)

        response = self.client.post(self.path, {"language": "he", "photo": self.upload()})
        self.assertEqual(response.status_code, 200, response.content[:200])
        data = response.json()
        self.assertTrue(0 <= data["model_score"] <= 1)
        self.assertAlmostEqual(data["classification_cutoff"], CLASSIFICATION_CUTOFF)
        self.assertEqual(set(data["metrics"]), {
            "lines", "words", "above_baseline", "below_baseline", "word_gaps", "large_gaps",
        })
        self.assertTrue(all(isinstance(value, int) and value >= 0 for value in data["metrics"].values()))
        for key in ("annotated_image", "heatmap_image"):
            with self.subTest(key=key), Image.open(BytesIO(base64.b64decode(data[key], validate=True))) as image:
                self.assertEqual(image.format, "PNG")
                self.assertGreater(image.width, 0)
                image.verify()

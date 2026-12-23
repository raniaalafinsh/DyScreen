"""Validates uploaded photos and returns analysis results or safe API errors."""
import logging
import tempfile
from pathlib import Path
from urllib.parse import urlsplit

from django.http import JsonResponse
from PIL import Image, ImageOps, UnidentifiedImageError

from .services.analysis import InsufficientHandwriting, analyze_image

logger = logging.getLogger(__name__)
max_upload_bytes = 10 * 1024 * 1024

def analyze(request):
    origin = request.headers.get("Origin")
    if origin:
        parsed = urlsplit(origin)
        if parsed.scheme not in ("http", "https") or parsed.hostname not in (
            "localhost", "127.0.0.1"
        ):
            return JsonResponse({"error": "origin_not_allowed"}, status=403)

    def respond(data, status=200):
        response = JsonResponse(data, status=status)
        response["Cache-Control"] = "no-store"
        if origin:
            response["Access-Control-Allow-Origin"] = origin
            response["Vary"] = "Origin"
        return response

    if request.method != "POST":
        return respond({"error": "method_not_allowed"}, 405)
    try:
        content_length = int(request.META.get("CONTENT_LENGTH") or 0)
    except ValueError:
        return respond({"error": "invalid_size"}, 400)
    if content_length > max_upload_bytes + 65536:
        return respond({"error": "invalid_size"}, 400)
    # Older mobile clients omit language; their existing workflow is Hebrew.
    language = request.POST.get("language", "he")
    if language == "ar":
        return respond({"error": "arabic_model_not_available"}, 422)
    if language != "he":
        return respond({"error": "invalid_language"}, 400)
    upload = request.FILES.get("photo")
    if not upload or not 0 < upload.size <= max_upload_bytes:
        return respond({"error": "invalid_size"}, 400)

    with tempfile.TemporaryDirectory(prefix="dyscreen-") as temp:
        source = Path(temp, "sample.png")
        try:
            with Image.open(upload) as image:
                if (
                    image.format not in ("PNG", "JPEG")
                    or image.width * image.height > 20_000_000
                ):
                    return respond({"error": "invalid_photo"}, 400)
                ImageOps.exif_transpose(image).convert("RGB").save(source)
        except (UnidentifiedImageError, Image.DecompressionBombError, OSError, ValueError):
            return respond({"error": "invalid_photo"}, 400)

        try:
            return respond(analyze_image(source, temp))
        except InsufficientHandwriting:
            return respond({'error': 'insufficient_handwriting'}, 422)
        except Exception:
            logger.exception("Handwriting analysis failed")
            return respond({"error": "analysis_failed"}, 500)


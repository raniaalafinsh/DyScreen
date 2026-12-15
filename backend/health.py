"""Reports API availability without loading TensorFlow or running the model."""
from django.http import JsonResponse


def health(request):
    response = JsonResponse({"status": "ok", "service": "dyscreen-api"})
    response["Cache-Control"] = "no-store"
    return response


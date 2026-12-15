"""Maps API URLs to their Django request handlers."""
from django.urls import path
from .views import analyze
from .health import health

urlpatterns = [
    path('api/health/', health),
    path('api/analyze/', analyze),
]


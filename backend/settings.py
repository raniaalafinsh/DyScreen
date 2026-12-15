"""Configures Django for the local DyScreen development server."""
SECRET_KEY = "dyscreen-local-development"
ALLOWED_HOSTS = ["localhost", "127.0.0.1"]
ROOT_URLCONF = "backend.urls"
DATA_UPLOAD_MAX_MEMORY_SIZE = 12 * 1024 * 1024
FILE_UPLOAD_MAX_MEMORY_SIZE = DATA_UPLOAD_MAX_MEMORY_SIZE


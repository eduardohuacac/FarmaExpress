import os
from dotenv import load_dotenv

load_dotenv()

BASE_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))


class Config:
    DEBUG = os.getenv("FLASK_DEBUG", "false").lower() == "true"
    ENABLE_DEMO_UI = os.getenv("ENABLE_DEMO_UI", "true").lower() == "true"

    SQLALCHEMY_DATABASE_URI = os.getenv("DATABASE_URL", "sqlite:///recetas.db")
    SQLALCHEMY_TRACK_MODIFICATIONS = False

    CORS_ORIGINS = os.getenv("CORS_ORIGINS", "*")
    MAX_CONTENT_LENGTH = int(os.getenv("MAX_UPLOAD_MB", "10")) * 1024 * 1024
    ALLOWED_EXTENSIONS = {"png", "jpg", "jpeg", "webp"}

    STORAGE_DIR = os.path.join(BASE_DIR, "storage")
    BLUR_THRESHOLD = float(os.getenv("BLUR_THRESHOLD", "100.0"))
    YOLO_MODEL_PATH = os.path.join(BASE_DIR, os.getenv("YOLO_MODEL_PATH", "models/firma_sello.pt"))
    YOLO_CONFIDENCE = float(os.getenv("YOLO_CONFIDENCE", "0.50"))
    YOLO_DEVICE = os.getenv("YOLO_DEVICE", "auto")
    OCR_LANG = os.getenv("OCR_LANG", "es")
    OCR_DEVICE = os.getenv("OCR_DEVICE", "gpu:0")
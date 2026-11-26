import logging
import os
from flask import Flask, jsonify, request
from flask_cors import CORS

from .config import Config
from .models import db
from .routes.api_v1 import api_v1_bp
from .routes.demo_ui import demo_ui_bp


def create_app(config_class=Config) -> Flask:
    app = Flask(__name__, instance_relative_config=True)
    app.config.from_object(config_class)

    os.makedirs(app.config["STORAGE_DIR"], exist_ok=True)
    os.makedirs(app.instance_path, exist_ok=True)

    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
    )

    CORS(app, resources={r"/api/*": {"origins": app.config["CORS_ORIGINS"]}})
    db.init_app(app)

    with app.app_context():
        db.create_all()

    app.register_blueprint(api_v1_bp)
    if app.config["ENABLE_DEMO_UI"]:
        app.register_blueprint(demo_ui_bp)

    @app.errorhandler(413)
    def archivo_demasiado_grande(_):
        return jsonify({
            "ok": False,
            "estado": "ARCHIVO_MUY_GRANDE",
            "mensaje": f"La imagen supera el límite de {app.config['MAX_CONTENT_LENGTH'] // (1024 * 1024)} MB.",
            "data": None,
        }), 413

    @app.errorhandler(500)
    def error_interno(err):
        app.logger.exception("Error interno no controlado: %s", err)
        if request.path.startswith("/api/"):
            return jsonify({
                "ok": False,
                "estado": "ERROR_INTERNO",
                "mensaje": "Ocurrió un error procesando la solicitud.",
                "data": None,
            }), 500
        return "Error interno del servidor", 500

    return app
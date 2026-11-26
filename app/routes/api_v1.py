import os
import uuid
from flask import Blueprint, current_app, jsonify, request, send_from_directory
from werkzeug.utils import secure_filename

from app.models import Receta, db
from app.services.pipeline import ejecutar_validacion_receta
from app.services.stamp_signature import modelo_yolo_disponible

api_v1_bp = Blueprint("api_v1", __name__, url_prefix="/api/v1")


def _extension_permitida(filename: str) -> bool:
    if "." not in filename:
        return False
    ext = filename.rsplit(".", 1)[1].lower()
    return ext in current_app.config["ALLOWED_EXTENSIONS"]


@api_v1_bp.route("/health", methods=["GET"])
def health():
    return jsonify({
        "ok": True,
        "estado": "ONLINE",
        "data": {
            "yolo_modelo_cargado": modelo_yolo_disponible(current_app.config["YOLO_MODEL_PATH"]),
            "ocr_device": current_app.config["OCR_DEVICE"],
            "blur_threshold": current_app.config["BLUR_THRESHOLD"],
        },
    })


@api_v1_bp.route("/recetas/validar", methods=["POST"])
def validar_receta():
    if "imagen" not in request.files:
        return jsonify({
            "ok": False,
            "estado": "ERROR_VALIDACION",
            "mensaje": "Debes adjuntar el campo 'imagen' en multipart/form-data.",
            "data": None,
        }), 400

    archivo = request.files["imagen"]
    if not archivo.filename:
        return jsonify({
            "ok": False,
            "estado": "ERROR_VALIDACION",
            "mensaje": "El nombre de archivo está vacío.",
            "data": None,
        }), 400

    nombre_seguro = secure_filename(archivo.filename)
    if not _extension_permitida(nombre_seguro):
        return jsonify({
            "ok": False,
            "estado": "FORMATO_NO_SOPORTADO",
            "mensaje": "Formato no permitido. Usa JPG, PNG o WEBP.",
            "data": None,
        }), 400

    ext = nombre_seguro.rsplit(".", 1)[1].lower()
    nombre_final = f"{uuid.uuid4().hex}.{ext}"
    ruta_archivo = os.path.join(current_app.config["STORAGE_DIR"], nombre_final)
    archivo.save(ruta_archivo)

    sim_firma = request.form.get("simular_firma", "true").lower() == "true"
    sim_sello = request.form.get("simular_sello", "true").lower() == "true"

    resultado = ejecutar_validacion_receta(
        image_path=ruta_archivo,
        config=current_app.config,
        simular_firma=sim_firma,
        simular_sello=sim_sello,
    )

    if not resultado["ok"]:
        if os.path.exists(ruta_archivo):
            os.remove(ruta_archivo)
        return jsonify({
            "ok": False,
            "estado": resultado["estado"],
            "mensaje": resultado["mensaje"],
            "data": {
                "calidad": resultado.get("calidad"),
                "validacion_visual": resultado.get("validacion_visual"),
            },
        }), resultado["http_status"]

    receta = Receta(
        estado=resultado["estado"],
        archivo=nombre_final,
        calidad=resultado["calidad"],
        validacion_visual=resultado["validacion_visual"],
        ocr=resultado["ocr"],
    )
    db.session.add(receta)
    db.session.commit()

    return jsonify({
        "ok": True,
        "estado": receta.estado,
        "mensaje": resultado["mensaje"],
        "data": receta.to_dict(),
    }), 201


@api_v1_bp.route("/recetas", methods=["GET"])
def listar_recetas():
    estado = request.args.get("estado")
    query = Receta.query.order_by(Receta.creado_en.desc())
    if estado:
        query = query.filter_by(estado=estado)

    recetas = [r.to_dict() for r in query.all()]
    return jsonify({
        "ok": True,
        "estado": "OK",
        "mensaje": f"{len(recetas)} receta(s) encontradas.",
        "data": recetas,
    })


@api_v1_bp.route("/recetas/<int:receta_id>", methods=["GET"])
def obtener_receta(receta_id: int):
    receta = db.session.get(Receta, receta_id)
    if not receta:
        return jsonify({
            "ok": False,
            "estado": "NO_ENCONTRADA",
            "mensaje": "Receta no encontrada.",
            "data": None,
        }), 404

    return jsonify({
        "ok": True,
        "estado": "OK",
        "mensaje": "Receta encontrada.",
        "data": receta.to_dict(),
    })


@api_v1_bp.route("/recetas/<int:receta_id>/decision", methods=["PATCH", "POST"])
def decidir_receta(receta_id: int):
    receta = db.session.get(Receta, receta_id)
    if not receta:
        return jsonify({
            "ok": False,
            "estado": "NO_ENCONTRADA",
            "mensaje": "Receta no encontrada.",
            "data": None,
        }), 404

    payload = request.get_json(silent=True) or {}
    nuevo_estado = payload.get("estado")
    observacion = payload.get("observacion")

    if nuevo_estado not in ("APROBADA", "RECHAZADA_FARMACEUTICO"):
        return jsonify({
            "ok": False,
            "estado": "ERROR_VALIDACION",
            "mensaje": "El estado debe ser 'APROBADA' o 'RECHAZADA_FARMACEUTICO'.",
            "data": None,
        }), 400

    receta.estado = nuevo_estado
    if observacion is not None:
        receta.observacion_farmaceutico = str(observacion).strip() or None
    db.session.commit()

    return jsonify({
        "ok": True,
        "estado": receta.estado,
        "mensaje": "Decisión registrada correctamente.",
        "data": receta.to_dict(),
    })


@api_v1_bp.route("/recetas/imagenes/<path:filename>", methods=["GET"])
def servir_imagen(filename: str):
    return send_from_directory(current_app.config["STORAGE_DIR"], filename)
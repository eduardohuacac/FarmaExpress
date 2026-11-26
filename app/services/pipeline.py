from .quality_check import verificar_nitidez
from .stamp_signature import detectar_firma_y_sello
from .ocr_reader import leer_receta


def ejecutar_validacion_receta(
    image_path: str,
    config: dict,
    simular_firma: bool = True,
    simular_sello: bool = True,
) -> dict:
    """
    Ejecuta el embudo completo de pre-validación:
    1. Nitidez (OpenCV) -> bloquea con 400 si está borrosa o dañada.
    2. Firma y sello (YOLO) -> bloquea con 422 si falta firma o sello.
    3. Lectura OCR (PaddleOCR) -> extrae datos de apoyo para el farmacéutico.
    """
    calidad = verificar_nitidez(image_path, umbral=config["BLUR_THRESHOLD"])
    if not calidad["imagen_valida"]:
        return {
            "ok": False,
            "http_status": 400,
            "estado": "IMAGEN_INVALIDA",
            "mensaje": "El archivo enviado no es una imagen válida.",
            "calidad": calidad,
        }

    if not calidad["es_nitida"]:
        return {
            "ok": False,
            "http_status": 400,
            "estado": "RECHAZADA_CALIDAD",
            "mensaje": "La fotografía está borrosa. Por favor, sube una imagen con mejor calidad.",
            "calidad": calidad,
        }

    validacion_visual = detectar_firma_y_sello(
        image_path=image_path,
        model_path=config["YOLO_MODEL_PATH"],
        confianza_min=config["YOLO_CONFIDENCE"],
        device=config["YOLO_DEVICE"],
        simular_firma=simular_firma,
        simular_sello=simular_sello,
    )
    if not validacion_visual["valido"]:
        faltantes_txt = " y ".join(validacion_visual["faltantes"])
        return {
            "ok": False,
            "http_status": 422,
            "estado": "EN_DUDA",
            "mensaje": f"La receta está en duda: no se detectó {faltantes_txt}. No puede enviarse a revisión.",
            "calidad": calidad,
            "validacion_visual": validacion_visual,
        }

    ocr_info = leer_receta(
        image_path=image_path,
        lang=config["OCR_LANG"],
        device=config["OCR_DEVICE"],
    )

    return {
        "ok": True,
        "http_status": 201,
        "estado": "PENDIENTE_REVISION",
        "mensaje": "Receta pre-validada correctamente. Enviada a revisión del químico farmacéutico.",
        "calidad": calidad,
        "validacion_visual": validacion_visual,
        "ocr": ocr_info,
    }
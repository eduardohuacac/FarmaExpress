import os

_model_cache = {}


def _resolver_dispositivo(device_cfg: str) -> str:
    import torch

    if device_cfg == "auto":
        return "0" if torch.cuda.is_available() else "cpu"
    if device_cfg != "cpu" and not torch.cuda.is_available():
        return "cpu"
    return device_cfg


def _get_model(model_path: str):
    if not os.path.exists(model_path):
        return None
    if model_path not in _model_cache:
        from ultralytics import YOLO
        _model_cache[model_path] = YOLO(model_path)
    return _model_cache[model_path]


def modelo_yolo_disponible(model_path: str) -> bool:
    return os.path.exists(model_path)


def detectar_firma_y_sello(
    image_path: str,
    model_path: str,
    confianza_min: float = 0.50,
    device: str = "auto",
    simular_firma: bool = True,
    simular_sello: bool = True,
) -> dict:
    model = _get_model(model_path)

    if model is None:
        faltantes = []
        if not simular_firma:
            faltantes.append("firma")
        if not simular_sello:
            faltantes.append("sello")
        return {
            "modo": "simulado",
            "tiene_firma": simular_firma,
            "tiene_sello": simular_sello,
            "valido": len(faltantes) == 0,
            "faltantes": faltantes,
            "detecciones": [],
        }

    dispositivo = _resolver_dispositivo(device)
    results = model.predict(
        source=image_path,
        conf=confianza_min,
        imgsz=960,
        device=dispositivo,
        verbose=False,
    )

    clases_detectadas = set()
    detecciones = []

    for r in results:
        for box in r.boxes:
            cls_id = int(box.cls[0])
            nombre = model.names[cls_id].lower()
            conf = round(float(box.conf[0]), 3)
            coords = [round(float(x), 1) for x in box.xyxy[0].tolist()]
            clases_detectadas.add(nombre)
            detecciones.append({"clase": nombre, "confianza": conf, "bbox": coords})

    tiene_firma = "firma" in clases_detectadas
    tiene_sello = "sello" in clases_detectadas

    faltantes = []
    if not tiene_firma:
        faltantes.append("firma")
    if not tiene_sello:
        faltantes.append("sello")

    return {
        "modo": "yolo",
        "dispositivo": dispositivo,
        "tiene_firma": tiene_firma,
        "tiene_sello": tiene_sello,
        "valido": len(faltantes) == 0,
        "faltantes": faltantes,
        "detecciones": detecciones,
    }
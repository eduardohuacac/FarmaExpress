import cv2


def verificar_nitidez(image_path: str, umbral: float = 100.0) -> dict:
    """Verifica que el archivo sea una imagen válida y evalúa su nitidez."""
    img = cv2.imread(image_path, cv2.IMREAD_GRAYSCALE)
    if img is None:
        return {
            "imagen_valida": False,
            "es_nitida": False,
            "puntaje": 0.0,
            "umbral": umbral,
            "error": "No se pudo decodificar la imagen.",
        }
    gris = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY) if img.ndim == 3 else img
    h, w = gris.shape
    if w > 1000:
        gris = cv2.resize(gris, (1000, int(h * 1000 / w)), interpolation=cv2.INTER_AREA)

    puntaje = float(cv2.Laplacian(gris, cv2.CV_64F).var())
    puntaje = float(cv2.Laplacian(img, cv2.CV_64F).var())
    return {
        "imagen_valida": True,
        "es_nitida": puntaje >= umbral,
        "puntaje": round(puntaje, 2),
        "umbral": umbral,
    }
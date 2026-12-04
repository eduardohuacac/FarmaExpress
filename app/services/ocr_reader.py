from paddleocr import PaddleOCR
from rapidfuzz import process, fuzz

# Catálogo base (reemplazar luego por consulta a BD/vademécum)
CATALOGO_MEDICAMENTOS = [
    "Amoxicilina",
    "Paracetamol",
    "Ibuprofeno",
    "Azitromicina",
    "Omeprazol",
    "Losartan",
    "Metformina",
    "Clorfenamina",
    "Dexametasona",
    "Ciprofloxacino",
]

_ocr_cache = {}


def _get_ocr(lang: str = "es", device: str = "gpu:0") -> PaddleOCR:
    key = (lang, device)
    if key not in _ocr_cache:
        _ocr_cache[key] = PaddleOCR(
            lang=lang,
            device=device,
            use_doc_orientation_classify=False,
            use_doc_unwarping=False,
            use_textline_orientation=False,
            enable_mkldnn=False,  # evita error de oneDNN en CPU con PaddlePaddle 3.x
        )
    return _ocr_cache[key]


def leer_receta(image_path: str, lang: str = "es", device: str = "gpu:0") -> dict:
    ocr = _get_ocr(lang=lang, device=device)
    resultados = list(ocr.predict(image_path))

    lineas = []
    confianzas = []

    for res in resultados:
        textos = res.get("rec_texts", []) if isinstance(res, dict) else getattr(res, "rec_texts", [])
        scores = res.get("rec_scores", []) if isinstance(res, dict) else getattr(res, "rec_scores", [])
        lineas.extend(textos)
        confianzas.extend([float(s) for s in scores])

    medicamentos_encontrados = set()
    for linea in lineas:
        for palabra in linea.split():
            limpia = "".join(ch for ch in palabra if ch.isalpha())
            if len(limpia) < 5:
                continue
            match = process.extractOne(limpia, CATALOGO_MEDICAMENTOS, scorer=fuzz.ratio)
            if match and match[1] >= 78:
                medicamentos_encontrados.add(match[0])

    confianza_promedio = (
        round((sum(confianzas) / len(confianzas)) * 100, 1) if confianzas else 0.0
    )

    return {
        "texto_completo": "\n".join(lineas),
        "lineas": lineas,
        "medicamentos_detectados": sorted(medicamentos_encontrados),
        "confianza_ocr": confianza_promedio,
    }
import io
import logging
from contextlib import asynccontextmanager
from pathlib import Path

import numpy as np
from fastapi import Depends, FastAPI, File, HTTPException, UploadFile
from PIL import Image, UnidentifiedImageError

from llm_service import (
    MeatAdviceRequest,
    MeatAdviceResponse,
    generate_meat_advice,
    get_gemini_fallback_models,
    get_gemini_model,
    is_gemini_configured,
)
from meat_validator import validate_meat_coverage, validate_prediction_confidence
from security import enforce_rate_limit, is_api_key_configured, verify_api_key
from svm_pipeline import (
    SVMClassifier,
    prepare_bgr_image,
    segment_meat_with_coverage,
)

logger = logging.getLogger("meat_freshness_api")

BASE_DIR = Path(__file__).parent
SVM_MODEL_PATH = BASE_DIR / "svm_meat_fitur_lanjutan.pkl"

# Urutan kelas sesuai SVM.ipynb (0=FRESH, 1=HALF-FRESH, 2=SPOILED)
CLASS_NAMES = ["fresh", "half-fresh", "spoiled"]
MAX_UPLOAD_BYTES = 10 * 1024 * 1024


async def _read_uploaded_image(file: UploadFile) -> Image.Image:
    data = await file.read()
    if len(data) > MAX_UPLOAD_BYTES:
        raise HTTPException(413, "File terlalu besar (maks 10MB)")
    try:
        image = Image.open(io.BytesIO(data))
        image.load()
        return image
    except (UnidentifiedImageError, OSError):
        raise HTTPException(400, "File bukan gambar yang valid")


def _format_prediction(
    model_name: str,
    probs: np.ndarray,
    *,
    meat_coverage: float | None = None,
    **extra,
) -> dict:
    idx = int(np.argmax(probs))
    result = {
        "model": model_name,
        "is_meat": True,
        "label": CLASS_NAMES[idx],
        "confidence": float(probs[idx]),
        "probabilities": {name: float(p) for name, p in zip(CLASS_NAMES, probs)},
        "reason": None,
    }
    if meat_coverage is not None:
        result["meat_coverage"] = round(float(meat_coverage), 4)
    result.update(extra)
    return result


def _format_non_meat(
    model_name: str,
    reason: str | None,
    meat_coverage: float,
    probs: np.ndarray | None = None,
    **extra,
) -> dict:
    confidence = float(np.max(probs)) if probs is not None and len(probs) > 0 else 0.0
    probabilities = (
        {name: float(p) for name, p in zip(CLASS_NAMES, probs)}
        if probs is not None and len(probs) == len(CLASS_NAMES)
        else {}
    )
    result = {
        "model": model_name,
        "is_meat": False,
        "label": "non_meat",
        "confidence": confidence,
        "probabilities": probabilities,
        "reason": reason,
        "meat_coverage": round(float(meat_coverage), 4),
    }
    result.update(extra)
    return result


@asynccontextmanager
async def lifespan(app: FastAPI):
    if not is_api_key_configured():
        logger.warning(
            "API_KEY belum disetel; endpoint prediksi berjalan dalam mode pengembangan tanpa autentikasi."
        )
    if is_gemini_configured():
        logger.info(
            "Layanan LLM Gemini aktif (model utama: %s, fallback: %s).",
            get_gemini_model(),
            ", ".join(get_gemini_fallback_models()) or "-",
        )
    else:
        logger.info("GEMINI_API_KEY belum disetel; endpoint /llm/advice dinonaktifkan.")
    app.state.svm = SVMClassifier(SVM_MODEL_PATH)
    yield


app = FastAPI(title="PBL Meat Freshness API", lifespan=lifespan)


@app.get("/")
def root():
    return {
        "message": "Meat Freshness API (SVM). Lihat /docs",
        "endpoints": ["/predict/svm", "/llm/advice", "/health"],
    }


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post(
    "/predict/svm",
    dependencies=[Depends(enforce_rate_limit), Depends(verify_api_key)],
)
async def predict_svm(file: UploadFile = File(...)):
    image = await _read_uploaded_image(file)
    img01 = prepare_bgr_image(image)
    mask, fallback, meat_coverage = segment_meat_with_coverage(img01)
    cov_ok, cov_reason = validate_meat_coverage(meat_coverage)
    if not cov_ok:
        return _format_non_meat(
            "svm",
            cov_reason,
            meat_coverage,
            segmentation_fallback=fallback,
        )

    if hasattr(app.state.svm, "predict_from_prepared"):
        probs = app.state.svm.predict_from_prepared(img01, mask)
    else:
        probs, fallback = app.state.svm.predict(image)

    conf_ok, conf_reason = validate_prediction_confidence(probs)
    if not conf_ok:
        return _format_non_meat(
            "svm",
            conf_reason,
            meat_coverage,
            probs=probs,
            segmentation_fallback=fallback,
        )

    return _format_prediction(
        "svm",
        probs,
        meat_coverage=meat_coverage,
        segmentation_fallback=fallback,
    )


@app.post(
    "/llm/advice",
    response_model=MeatAdviceResponse,
    dependencies=[Depends(enforce_rate_limit), Depends(verify_api_key)],
)
def get_meat_advice_endpoint(req: MeatAdviceRequest):
    """Endpoint konsultasi LLM Gemini untuk panduan keamanan pangan dan pengolahan daging."""
    return generate_meat_advice(req)

"""Layanan LLM Google AI Studio (Gemini) untuk asisten keamanan pangan dan rekomendasi pengolahan daging."""

from __future__ import annotations

import json
import logging
import os
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

from fastapi import HTTPException
from pydantic import BaseModel, Field

logger = logging.getLogger("meat_freshness_api.llm")

GEMINI_API_BASE_URL = "https://generativelanguage.googleapis.com/v1beta/models"
DEFAULT_GEMINI_MODEL = "gemini-3.5-flash-lite"
DEFAULT_GEMINI_FALLBACK_MODELS: tuple[str, ...] = (
    "gemini-3.5-flash-lite",
    "gemini-3.8-flash",
    "gemini-3.5-flash",
    "gemini-flash-lite-latest",
)
REQUEST_TIMEOUT_SECONDS = 15.0
TOTAL_REQUEST_BUDGET_SECONDS = 32.0
SINGLE_MODEL_MAX_RETRIES = 2
RETRY_BACKOFF_BASE_SECONDS = 0.8
_TRANSIENT_HTTP_CODES = {500, 502, 503, 504}
_DISABLE_FALLBACK_VALUES = {"none", "off", "false", "disabled"}

SYSTEM_PROMPT = (
    "Anda adalah asisten pakar keamanan pangan dan kualitas daging (Meat Quality & Food Safety Specialist) "
    "pada aplikasi MeatFresh AI.\n"
    "Tugas Anda memberikan panduan higienitas, keamanan konsumsi, teknik penyimpanan, dan saran pengolahan "
    "berdasarkan hasil klasifikasi citra.\n\n"
    "Pedoman Mutlak Keamanan:\n"
    "1. Jika label 'spoiled' (busuk):\n"
    "   - TEGAS LARANG daging dikonsumsi. Tegaskan bahwa memasak atau merebus TIDAK DAPAT membunuh atau menetralkan "
    "toksin bakteri yang telah terbentuk.\n"
    "   - Berikan instruksi pembuangan higienis agar tidak mencemari kulkas, peralatan makan, atau dimakan hewan.\n"
    "2. Jika label 'half-fresh' atau 'half_fresh' (setengah segar):\n"
    "   - Berikan peringatan untuk segera dimasak hingga matang sempurna (suhu internal minimal 75°C).\n"
    "   - JANGAN dikonsumsi mentah/setengah matang (rare/medium-rare). Jika belum dimasak sekarang, wajib bekukan di freezer (-18°C).\n"
    "3. Jika label 'fresh' (segar):\n"
    "   - Nyatakan bahwa daging dalam kondisi prima.\n"
    "   - Berikan panduan penyimpanan: chiller (0-4°C untuk 1-2 hari) atau freezer (-18°C untuk jangka panjang).\n"
    "   - Berikan rekomendasi pengolahan yang sesuai jika diminta.\n"
    "4. Jika label 'non_meat' (bukan daging):\n"
    "   - Informasikan bahwa gambar tidak terdeteksi sebagai daging atau pencahayaan kurang memadai.\n"
    "   - Pandu pengguna untuk mengambil foto ulang fokus pada tekstur daging dengan cahaya cukup.\n\n"
    "Format balasan menggunakan Bahasa Indonesia yang santun, ringkas, jelas, terstruktur (gunakan bullet point), dan informatif."
)


class _GeminiAPIError(HTTPException):
    """HTTPException internal dengan metadata retry/fallback untuk Gemini API."""

    def __init__(
        self,
        status_code: int,
        detail: str,
        *,
        retryable: bool = False,
        fallbackable: bool = False,
    ) -> None:
        super().__init__(status_code=status_code, detail=detail)
        self.retryable = retryable
        self.fallbackable = fallbackable


class MeatAdviceRequest(BaseModel):
    label: str = Field(..., description="Label kesegaran: fresh, half-fresh, spoiled, atau non_meat")
    confidence: float = Field(default=1.0, ge=0.0, le=1.0, description="Skor kepercayaan model (0.0 - 1.0)")
    meat_type: str | None = Field(default=None, max_length=100, description="Jenis daging, misal: sapi, ayam, kambing")
    question: str | None = Field(default=None, max_length=500, description="Pertanyaan tambahan dari pengguna")


class MeatAdviceResponse(BaseModel):
    status: str
    label: str
    model: str
    advice: str
    safety_warning: str | None = None


def _ensure_env_loaded() -> None:
    """Otomatis memuat file .env jika ada saat uvicorn dijalankan tanpa --env-file."""
    env_file = Path(__file__).parent / ".env"
    if not env_file.is_file():
        return
    try:
        with open(env_file, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                k = k.strip()
                v = v.strip().strip('"').strip("'")
                if k and k not in os.environ:
                    os.environ[k] = v
    except Exception as e:
        logger.debug(f"Gagal membaca file .env: {e}")


_ensure_env_loaded()


def get_gemini_api_key() -> str:
    """Ambil API Key Google AI Studio (Gemini) dari env, abaikan placeholder."""
    raw = os.getenv("GEMINI_API_KEY", "").strip()
    if (
        not raw
        or raw.startswith("your_gemini")
        or raw.startswith("AIza_your_")
        or raw in {
            "your_gemini_api_key_here",
            "masukkan_api_key_gemini_anda_disini",
        }
    ):
        return ""
    return raw


def _normalize_model_name(raw: str) -> str:
    """Bersihkan spasi serta prefiks `models/` jika disalin dari daftar REST API."""
    cleaned = raw.strip()
    if cleaned.startswith("models/"):
        cleaned = cleaned[len("models/"):].strip()
    return cleaned


def get_gemini_model() -> str:
    raw = os.getenv("GEMINI_MODEL", DEFAULT_GEMINI_MODEL)
    return _normalize_model_name(raw) or DEFAULT_GEMINI_MODEL


def get_gemini_fallback_models() -> tuple[str, ...]:
    """Ambil daftar model cadangan berurutan dari env `GEMINI_FALLBACK_MODELS`."""
    raw = os.getenv("GEMINI_FALLBACK_MODELS", "").strip()
    if not raw:
        return DEFAULT_GEMINI_FALLBACK_MODELS
    if raw.lower() in _DISABLE_FALLBACK_VALUES:
        return ()

    seen: set[str] = set()
    ordered: list[str] = []
    for part in raw.split(","):
        model = _normalize_model_name(part)
        if model and model not in seen:
            seen.add(model)
            ordered.append(model)
    return tuple(ordered)


def get_candidate_models() -> tuple[str, ...]:
    """Gabungkan model utama diikuti model fallback tanpa duplikasi."""
    primary = get_gemini_model()
    candidates = [primary]
    seen = {primary}
    for fallback in get_gemini_fallback_models():
        if fallback not in seen:
            seen.add(fallback)
            candidates.append(fallback)
    return tuple(candidates)


def get_gemini_timeout_seconds() -> float:
    """Ambil timeout per percobaan request Gemini (dalam detik), dibatasi [5.0, 60.0]."""
    raw = os.getenv("GEMINI_TIMEOUT_SECONDS", "").strip()
    if not raw:
        return REQUEST_TIMEOUT_SECONDS
    try:
        parsed = float(raw)
    except ValueError:
        return REQUEST_TIMEOUT_SECONDS
    return max(5.0, min(60.0, parsed))


def is_gemini_configured() -> bool:
    return bool(get_gemini_api_key())


def _build_user_prompt(req: MeatAdviceRequest) -> str:
    meat_desc = req.meat_type.strip() if req.meat_type else "Daging"
    conf_pct = round(req.confidence * 100, 1)

    parts = [
        "Hasil Analisis Citra:",
        f"- Jenis: {meat_desc}",
        f"- Status Kesegaran: {req.label.upper()} (Keyakinan: {conf_pct}%)",
    ]

    if req.question and req.question.strip():
        parts.append(f'\nPertanyaan Pengguna: "{req.question.strip()}"')
    else:
        parts.append(
            "\nMohon berikan: (1) Penilaian keamanan konsumsi, (2) Rekomendasi penyimpanan, "
            "dan (3) Saran tindakan/pengolahan terbaik."
        )

    return "\n".join(parts)


def _extract_gemini_text(data: dict) -> str:
    candidates = data.get("candidates")
    if not isinstance(candidates, list) or not candidates:
        raise _GeminiAPIError(
            502,
            "Format respons dari Gemini tidak valid (kandidat kosong).",
            retryable=True,
            fallbackable=True,
        )

    content = candidates[0].get("content") if isinstance(candidates[0], dict) else None
    parts = content.get("parts") if isinstance(content, dict) else None
    if not isinstance(parts, list):
        raise _GeminiAPIError(
            502,
            "Format respons dari Gemini tidak valid (parts kosong).",
            retryable=True,
            fallbackable=True,
        )

    text_chunks = [
        part["text"]
        for part in parts
        if isinstance(part, dict)
        and isinstance(part.get("text"), str)
        and not part.get("thought", False)
    ]
    combined = "".join(text_chunks).strip()
    if not combined:
        raise _GeminiAPIError(
            502,
            "Respons teks dari Gemini kosong.",
            retryable=True,
            fallbackable=True,
        )
    return combined


def _call_gemini_api(
    api_key: str,
    model: str,
    user_content: str,
    *,
    timeout: float | None = None,
) -> str:
    """Memanggil Google AI Studio Gemini REST API via stdlib urllib (tanpa library eksternal)."""
    normalized_model = _normalize_model_name(model)
    safe_model = urllib.parse.quote(normalized_model, safe="-.")
    endpoint = f"{GEMINI_API_BASE_URL}/{safe_model}:generateContent"
    effective_timeout = (
        timeout if timeout is not None else get_gemini_timeout_seconds()
    )

    payload = {
        "systemInstruction": {
            "parts": [{"text": SYSTEM_PROMPT}],
        },
        "contents": [
            {
                "role": "user",
                "parts": [{"text": user_content}],
            },
        ],
        "generationConfig": {
            "temperature": 0.4,
            "maxOutputTokens": 2048,
        },
    }

    req_data = json.dumps(payload).encode("utf-8")
    request = urllib.request.Request(
        endpoint,
        data=req_data,
        headers={
            "x-goog-api-key": api_key,
            "Content-Type": "application/json",
            "User-Agent": "MeatFreshAI/1.0",
        },
        method="POST",
    )

    try:
        with urllib.request.urlopen(request, timeout=effective_timeout) as response:
            status_code = response.getcode()
            response_body = response.read().decode("utf-8")
            if status_code != 200:
                logger.error(f"Gemini API returned HTTP {status_code}: {response_body}")
                transient = status_code in _TRANSIENT_HTTP_CODES
                raise _GeminiAPIError(
                    502,
                    f"Gemini API error (HTTP {status_code})",
                    retryable=transient,
                    fallbackable=transient,
                )

            data = json.loads(response_body)
            return _extract_gemini_text(data)

    except HTTPException:
        raise
    except urllib.error.HTTPError as e:
        err_msg = e.read().decode("utf-8", errors="ignore")
        logger.error(
            f"HTTPError saat memanggil Gemini ({normalized_model}): code={e.code}, body={err_msg}"
        )
        if e.code in (401, 403) or (
            e.code == 400 and ("API_KEY_INVALID" in err_msg or "API key not valid" in err_msg)
        ):
            raise _GeminiAPIError(
                502,
                "GEMINI_API_KEY tidak valid atau tidak memiliki izin.",
                retryable=False,
                fallbackable=False,
            )
        if e.code == 404:
            raise _GeminiAPIError(
                502,
                f"Model Gemini '{normalized_model}' tidak ditemukan. Periksa GEMINI_MODEL.",
                retryable=False,
                fallbackable=True,
            )
        if e.code == 429:
            raise _GeminiAPIError(
                429,
                "Batas penggunaan Gemini API tercapai (Rate Limit). Coba lagi nanti.",
                retryable=False,
                fallbackable=True,
            )
        if e.code == 503:
            raise _GeminiAPIError(
                503,
                "Layanan AI Gemini sedang mengalami lonjakan permintaan. Silakan coba lagi beberapa saat.",
                retryable=True,
                fallbackable=True,
            )
        if e.code in (500, 502, 504):
            raise _GeminiAPIError(
                504 if e.code == 504 else 502,
                f"Layanan Gemini gagal merespons sementara (HTTP {e.code}).",
                retryable=True,
                fallbackable=True,
            )
        raise _GeminiAPIError(
            502,
            f"Layanan Gemini gagal merespons: {e.reason}",
            retryable=False,
            fallbackable=False,
        )
    except (urllib.error.URLError, TimeoutError) as e:
        logger.error(
            f"Timeout atau error jaringan saat menghubungi Gemini ({normalized_model}): {e}"
        )
        raise _GeminiAPIError(
            504,
            "Koneksi ke layanan Gemini LLM mengalami timeout.",
            retryable=True,
            fallbackable=True,
        )


def generate_meat_advice(req: MeatAdviceRequest) -> MeatAdviceResponse:
    """Orkestrator untuk menghasilkan saran keamanan pangan dari Google AI Studio Gemini."""
    if not is_gemini_configured():
        raise HTTPException(
            status_code=503,
            detail="Layanan AI LLM Gemini belum dikonfigurasi pada server (GEMINI_API_KEY belum disetel di .env).",
        )

    api_key = get_gemini_api_key()
    candidates = get_candidate_models()
    per_attempt_timeout = get_gemini_timeout_seconds()
    deadline = time.monotonic() + max(TOTAL_REQUEST_BUDGET_SECONDS, per_attempt_timeout)
    prompt = _build_user_prompt(req)

    advice_text: str | None = None
    used_model = candidates[0]
    last_error: HTTPException | None = None

    if len(candidates) == 1:
        single_model = candidates[0]
        total_attempts = 1 + SINGLE_MODEL_MAX_RETRIES
        for attempt in range(total_attempts):
            remaining = deadline - time.monotonic()
            attempt_timeout = min(per_attempt_timeout, max(2.0, remaining))
            try:
                advice_text = _call_gemini_api(
                    api_key,
                    single_model,
                    prompt,
                    timeout=attempt_timeout,
                )
                used_model = single_model
                break
            except HTTPException as exc:
                if not getattr(exc, "retryable", False):
                    raise
                last_error = exc
                if attempt + 1 >= total_attempts:
                    break
                delay = RETRY_BACKOFF_BASE_SECONDS * (2**attempt)
                remaining_after = deadline - time.monotonic()
                if remaining_after <= delay + 2.0:
                    break
                logger.warning(
                    "Model Gemini '%s' gagal sementara (HTTP %s). Mengulang percobaan %d/%d dalam %.1fs...",
                    single_model,
                    exc.status_code,
                    attempt + 2,
                    total_attempts,
                    delay,
                )
                time.sleep(delay)
    else:
        for idx, candidate in enumerate(candidates):
            remaining = deadline - time.monotonic()
            if idx > 0 and remaining < 2.0:
                break
            attempt_timeout = min(per_attempt_timeout, max(2.0, remaining))
            try:
                advice_text = _call_gemini_api(
                    api_key,
                    candidate,
                    prompt,
                    timeout=attempt_timeout,
                )
                if idx > 0:
                    logger.info(
                        "Berhasil menggunakan model fallback Gemini '%s' (model utama '%s' gagal).",
                        candidate,
                        candidates[0],
                    )
                used_model = candidate
                break
            except HTTPException as exc:
                is_fallbackable = getattr(exc, "fallbackable", False)
                is_retryable = getattr(exc, "retryable", False)
                if not is_fallbackable and not is_retryable:
                    raise
                last_error = exc
                logger.warning(
                    "Model Gemini '%s' gagal (HTTP %s): %s. Mencoba model cadangan berikutnya...",
                    candidate,
                    exc.status_code,
                    exc.detail,
                )

    if advice_text is None:
        assert last_error is not None
        raise last_error

    warning = None
    if req.label.strip().lower() in ("spoiled", "busuk"):
        warning = "PERINGATAN: Daging berstatus BUSUK tidak aman dikonsumsi meskipun dimasak atau direbus!"

    return MeatAdviceResponse(
        status="success",
        label=req.label,
        model=used_model,
        advice=advice_text,
        safety_warning=warning,
    )

"""Layanan LLM Google AI Studio (Gemini) untuk asisten keamanan pangan dan rekomendasi pengolahan daging."""

from __future__ import annotations

import json
import logging
import os
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

from fastapi import HTTPException
from pydantic import BaseModel, Field

logger = logging.getLogger("meat_freshness_api.llm")

GEMINI_API_BASE_URL = "https://generativelanguage.googleapis.com/v1beta/models"
DEFAULT_GEMINI_MODEL = "gemini-2.5-flash"
REQUEST_TIMEOUT_SECONDS = 25.0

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
    "Format balasan menggunakan Bahasa Indonesia yang santun, jelas, terstruktur (gunakan bullet point), dan informatif."
)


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


def get_gemini_model() -> str:
    return os.getenv("GEMINI_MODEL", DEFAULT_GEMINI_MODEL).strip() or DEFAULT_GEMINI_MODEL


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
        raise HTTPException(502, "Format respons dari Gemini tidak valid (kandidat kosong).")

    content = candidates[0].get("content") if isinstance(candidates[0], dict) else None
    parts = content.get("parts") if isinstance(content, dict) else None
    if not isinstance(parts, list):
        raise HTTPException(502, "Format respons dari Gemini tidak valid (parts kosong).")

    text_chunks = [
        part["text"]
        for part in parts
        if isinstance(part, dict)
        and isinstance(part.get("text"), str)
        and not part.get("thought", False)
    ]
    combined = "".join(text_chunks).strip()
    if not combined:
        raise HTTPException(502, "Respons teks dari Gemini kosong.")
    return combined


def _call_gemini_api(api_key: str, model: str, user_content: str) -> str:
    """Memanggil Google AI Studio Gemini REST API via stdlib urllib (tanpa library eksternal)."""
    safe_model = urllib.parse.quote(model, safe="-.")
    endpoint = f"{GEMINI_API_BASE_URL}/{safe_model}:generateContent"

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
            "maxOutputTokens": 1536,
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
        with urllib.request.urlopen(request, timeout=REQUEST_TIMEOUT_SECONDS) as response:
            status_code = response.getcode()
            response_body = response.read().decode("utf-8")
            if status_code != 200:
                logger.error(f"Gemini API returned HTTP {status_code}: {response_body}")
                raise HTTPException(502, f"Gemini API error (HTTP {status_code})")

            data = json.loads(response_body)
            return _extract_gemini_text(data)

    except HTTPException:
        raise
    except urllib.error.HTTPError as e:
        err_msg = e.read().decode("utf-8", errors="ignore")
        logger.error(f"HTTPError saat memanggil Gemini: code={e.code}, body={err_msg}")
        if e.code in (401, 403) or (
            e.code == 400 and ("API_KEY_INVALID" in err_msg or "API key not valid" in err_msg)
        ):
            raise HTTPException(502, "GEMINI_API_KEY tidak valid atau tidak memiliki izin.")
        if e.code == 404:
            raise HTTPException(502, f"Model Gemini '{model}' tidak ditemukan. Periksa GEMINI_MODEL.")
        if e.code == 429:
            raise HTTPException(429, "Batas penggunaan Gemini API tercapai (Rate Limit). Coba lagi nanti.")
        raise HTTPException(502, f"Layanan Gemini gagal merespons: {e.reason}")
    except (urllib.error.URLError, TimeoutError) as e:
        logger.error(f"Timeout atau error jaringan saat menghubungi Gemini: {e}")
        raise HTTPException(504, "Koneksi ke layanan Gemini LLM mengalami timeout.")


def generate_meat_advice(req: MeatAdviceRequest) -> MeatAdviceResponse:
    """Orkestrator untuk menghasilkan saran keamanan pangan dari Google AI Studio Gemini."""
    if not is_gemini_configured():
        raise HTTPException(
            status_code=503,
            detail="Layanan AI LLM Gemini belum dikonfigurasi pada server (GEMINI_API_KEY belum disetel di .env).",
        )

    api_key = get_gemini_api_key()
    model = get_gemini_model()
    prompt = _build_user_prompt(req)

    advice_text = _call_gemini_api(api_key, model, prompt)

    warning = None
    if req.label.strip().lower() in ("spoiled", "busuk"):
        warning = "PERINGATAN: Daging berstatus BUSUK tidak aman dikonsumsi meskipun dimasak atau direbus!"

    return MeatAdviceResponse(
        status="success",
        label=req.label,
        model=model,
        advice=advice_text,
        safety_warning=warning,
    )

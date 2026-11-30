"""Layanan LLM Groq untuk asisten keamanan pangan dan rekomendasi pengolahan daging."""

from __future__ import annotations

import json
import logging
import os
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

from fastapi import HTTPException
from pydantic import BaseModel, Field

logger = logging.getLogger("meat_freshness_api.llm")

GROQ_API_URL = "https://api.groq.com/openai/v1/chat/completions"
DEFAULT_GROQ_MODEL = "qwen/qwen3.8-27b"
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
    "2. Jika label 'half-fresh' (setengah segar):\n"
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


def get_groq_api_key() -> str:
    """Ambil API Key Groq dari environment, mengabaikan placeholder default."""
    raw = os.getenv("GROQ_API_KEY", "").strip()
    if not raw or raw.startswith("gsk_your_groq") or raw == "gsk_masukkan_api_key_groq_anda_disini":
        return ""
    return raw


def get_groq_model() -> str:
    return os.getenv("GROQ_MODEL", DEFAULT_GROQ_MODEL).strip() or DEFAULT_GROQ_MODEL


def is_groq_configured() -> bool:
    return bool(get_groq_api_key())


def _build_user_prompt(req: MeatAdviceRequest) -> str:
    meat_desc = req.meat_type.strip() if req.meat_type else "Daging"
    conf_pct = round(req.confidence * 100, 1)

    parts = [
        f"Hasil Analisis Citra:",
        f"- Jenis: {meat_desc}",
        f"- Status Kesegaran: {req.label.upper()} (Keyakinan: {conf_pct}%)",
    ]

    if req.question and req.question.strip():
        parts.append(f"\nPertanyaan Pengguna: \"{req.question.strip()}\"")
    else:
        parts.append(
            "\nMohon berikan: (1) Penilaian keamanan konsumsi, (2) Rekomendasi penyimpanan, "
            "dan (3) Saran tindakan/pengolahan terbaik."
        )

    return "\n".join(parts)


def _call_groq_api(api_key: str, model: str, user_content: str) -> str:
    """Memanggil API Groq Chat Completions dengan fallback native urllib (tanpa ketergantungan library eksternal)."""
    payload = {
        "model": model,
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user", "content": user_content},
        ],
        "temperature": 0.4,
        "max_tokens": 800,
    }

    req_data = json.dumps(payload).encode("utf-8")
    request = urllib.request.Request(
        GROQ_API_URL,
        data=req_data,
        headers={
            "Authorization": f"Bearer {api_key}",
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
                logger.error(f"Groq API returned HTTP {status_code}: {response_body}")
                raise HTTPException(502, f"Groq API error (HTTP {status_code})")

            data = json.loads(response_body)
            choices = data.get("choices", [])
            if not choices or "message" not in choices[0]:
                raise HTTPException(502, "Format respons dari Groq tidak valid")

            return choices[0]["message"].get("content", "").strip()

    except urllib.error.HTTPError as e:
        err_msg = e.read().decode("utf-8", errors="ignore")
        logger.error(f"HTTPError saat memanggil Groq: code={e.code}, body={err_msg}")
        if e.code == 401:
            raise HTTPException(502, "GROQ_API_KEY tidak valid atau telah kadaluarsa.")
        if e.code == 429:
            raise HTTPException(429, "Batas penggunaan Groq API tercapai (Rate Limit). Coba lagi nanti.")
        raise HTTPException(502, f"Layanan Groq gagal merespons: {e.reason}")
    except (urllib.error.URLError, TimeoutError) as e:
        logger.error(f"Timeout atau error jaringan saat menghubungi Groq: {e}")
        raise HTTPException(504, "Koneksi ke layanan Groq LLM mengalami timeout.")


def generate_meat_advice(req: MeatAdviceRequest) -> MeatAdviceResponse:
    """Orkestrator untuk menghasilkan saran keamanan pangan dari LLM Groq."""
    if not is_groq_configured():
        raise HTTPException(
            status_code=503,
            detail="Layanan AI LLM Groq belum dikonfigurasi pada server (GROQ_API_KEY belum disetel di .env).",
        )

    api_key = get_groq_api_key()
    model = get_groq_model()
    prompt = _build_user_prompt(req)

    advice_text = _call_groq_api(api_key, model, prompt)

    warning = None
    if req.label.lower() in ("spoiled", "busuk"):
        warning = "PERINGATAN: Daging berstatus BUSUK tidak aman dikonsumsi meskipun dimasak atau direbus!"

    return MeatAdviceResponse(
        status="success",
        label=req.label,
        model=model,
        advice=advice_text,
        safety_warning=warning,
    )

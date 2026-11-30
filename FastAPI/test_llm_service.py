"""Unit tests untuk layanan LLM Groq (llm_service.py)."""

from __future__ import annotations

import io
import json
import os
import unittest
import urllib.error
from unittest.mock import MagicMock, patch

from fastapi import HTTPException
from llm_service import (
    MeatAdviceRequest,
    generate_meat_advice,
    get_groq_api_key,
    get_groq_model,
    is_groq_configured,
    _build_user_prompt,
    _call_groq_api,
)


class LLMServiceUnitTests(unittest.TestCase):
    def test_groq_api_key_ignores_placeholder_values(self):
        with patch.dict(os.environ, {"GROQ_API_KEY": "gsk_your_groq_api_key_here"}, clear=False):
            self.assertFalse(is_groq_configured())
            self.assertEqual(get_groq_api_key(), "")

        with patch.dict(os.environ, {"GROQ_API_KEY": ""}, clear=False):
            self.assertFalse(is_groq_configured())
            self.assertEqual(get_groq_api_key(), "")

        with patch.dict(os.environ, {"GROQ_API_KEY": "gsk_valid_key_123456789"}, clear=False):
            self.assertTrue(is_groq_configured())
            self.assertEqual(get_groq_api_key(), "gsk_valid_key_123456789")

    def test_groq_model_env_override(self):
        with patch.dict(os.environ, {"GROQ_MODEL": "llama-3.1-8b-instant"}, clear=False):
            self.assertEqual(get_groq_model(), "llama-3.1-8b-instant")

        with patch.dict(os.environ, {"GROQ_MODEL": ""}, clear=False):
            self.assertEqual(get_groq_model(), "qwen/qwen3.8-27b")

    def test_build_user_prompt_format(self):
        req = MeatAdviceRequest(
            label="half-fresh",
            confidence=0.88,
            meat_type="Daging Sapi",
            question="Apakah masih bisa digoreng?",
        )
        prompt = _build_user_prompt(req)
        self.assertIn("Daging Sapi", prompt)
        self.assertIn("HALF-FRESH", prompt)
        self.assertIn("88.0%", prompt)
        self.assertIn("Apakah masih bisa digoreng?", prompt)

    def test_generate_meat_advice_without_api_key_raises_503(self):
        with patch.dict(os.environ, {"GROQ_API_KEY": ""}, clear=False):
            req = MeatAdviceRequest(label="fresh", confidence=0.95)
            with self.assertRaises(HTTPException) as ctx:
                generate_meat_advice(req)
            self.assertEqual(ctx.exception.status_code, 503)

    @patch("llm_service._call_groq_api")
    def test_generate_meat_advice_success_and_spoiled_warning(self, mock_call):
        mock_call.return_value = "Jangan dikonsumsi! Buang segera ke tempat sampah tertutup."
        with patch.dict(os.environ, {"GROQ_API_KEY": "gsk_mock_valid_key"}, clear=False):
            req = MeatAdviceRequest(label="spoiled", confidence=0.99, meat_type="Daging Ayam")
            res = generate_meat_advice(req)

            self.assertEqual(res.status, "success")
            self.assertEqual(res.label, "spoiled")
            self.assertIn("Jangan dikonsumsi", res.advice)
            self.assertIsNotNone(res.safety_warning)
            self.assertIn("PERINGATAN", res.safety_warning)

    @patch("llm_service._call_groq_api")
    def test_generate_meat_advice_fresh_no_warning(self, mock_call):
        mock_call.return_value = "Daging segar dalam kondisi prima untuk dimasak."
        with patch.dict(os.environ, {"GROQ_API_KEY": "gsk_mock_valid_key"}, clear=False):
            req = MeatAdviceRequest(label="fresh", confidence=0.95, meat_type="Daging Sapi")
            res = generate_meat_advice(req)

            self.assertEqual(res.status, "success")
            self.assertEqual(res.label, "fresh")
            self.assertIsNone(res.safety_warning)

    @patch("urllib.request.urlopen")
    def test_call_groq_api_http_success(self, mock_urlopen):
        mock_response = MagicMock()
        mock_response.getcode.return_value = 200
        mock_response.read.return_value = json.dumps({
            "choices": [{"message": {"content": "Saran dari model Groq."}}]
        }).encode("utf-8")
        mock_urlopen.return_value.__enter__.return_value = mock_response

        content = _call_groq_api("gsk_key", "llama-3.3-70b-versatile", "Test prompt")
        self.assertEqual(content, "Saran dari model Groq.")

    @patch("urllib.request.urlopen")
    def test_call_groq_api_handles_rate_limit_429(self, mock_urlopen):
        fp = io.BytesIO(b'{"error": {"message": "Rate limit reached"}}')
        mock_urlopen.side_effect = urllib.error.HTTPError(
            url="https://api.groq.com",
            code=429,
            msg="Too Many Requests",
            hdrs={},
            fp=fp,
        )

        with self.assertRaises(HTTPException) as ctx:
            _call_groq_api("gsk_key", "llama-3.3-70b-versatile", "Test prompt")
        self.assertEqual(ctx.exception.status_code, 429)


if __name__ == "__main__":
    unittest.main()

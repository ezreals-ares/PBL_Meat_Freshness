"""Unit tests untuk layanan LLM Google AI Studio Gemini (llm_service.py)."""

from __future__ import annotations

import io
import json
import os
import unittest
import urllib.error
from unittest.mock import MagicMock, patch

from fastapi import HTTPException
from llm_service import (
    DEFAULT_GEMINI_MODEL,
    MeatAdviceRequest,
    _build_user_prompt,
    _call_gemini_api,
    generate_meat_advice,
    get_gemini_api_key,
    get_gemini_model,
    is_gemini_configured,
)


class LLMServiceUnitTests(unittest.TestCase):
    def test_gemini_api_key_ignores_placeholder_values(self):
        with patch.dict(os.environ, {"GEMINI_API_KEY": "your_gemini_api_key_here"}, clear=False):
            self.assertFalse(is_gemini_configured())
            self.assertEqual(get_gemini_api_key(), "")

        with patch.dict(os.environ, {"GEMINI_API_KEY": "AIza_your_key"}, clear=False):
            self.assertFalse(is_gemini_configured())
            self.assertEqual(get_gemini_api_key(), "")

        with patch.dict(os.environ, {"GEMINI_API_KEY": ""}, clear=False):
            self.assertFalse(is_gemini_configured())
            self.assertEqual(get_gemini_api_key(), "")

        with patch.dict(os.environ, {"GEMINI_API_KEY": "AIzaSyMockValidKey12345"}, clear=False):
            self.assertTrue(is_gemini_configured())
            self.assertEqual(get_gemini_api_key(), "AIzaSyMockValidKey12345")

    def test_gemini_model_env_override(self):
        with patch.dict(os.environ, {"GEMINI_MODEL": "gemini-2.5-flash-lite"}, clear=False):
            self.assertEqual(get_gemini_model(), "gemini-2.5-flash-lite")

        with patch.dict(os.environ, {"GEMINI_MODEL": ""}, clear=False):
            self.assertEqual(get_gemini_model(), DEFAULT_GEMINI_MODEL)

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
        with patch.dict(os.environ, {"GEMINI_API_KEY": ""}, clear=False):
            req = MeatAdviceRequest(label="fresh", confidence=0.95)
            with self.assertRaises(HTTPException) as ctx:
                generate_meat_advice(req)
            self.assertEqual(ctx.exception.status_code, 503)

    @patch("llm_service._call_gemini_api")
    def test_generate_meat_advice_success_and_spoiled_warning(self, mock_call):
        mock_call.return_value = "Jangan dikonsumsi! Buang segera ke tempat sampah tertutup."
        with patch.dict(os.environ, {"GEMINI_API_KEY": "AIzaSyMockKey"}, clear=False):
            req = MeatAdviceRequest(label="spoiled", confidence=0.99, meat_type="Daging Ayam")
            res = generate_meat_advice(req)

            self.assertEqual(res.status, "success")
            self.assertEqual(res.label, "spoiled")
            self.assertEqual(res.model, DEFAULT_GEMINI_MODEL)
            self.assertIn("Jangan dikonsumsi", res.advice)
            self.assertIsNotNone(res.safety_warning)
            self.assertIn("PERINGATAN", res.safety_warning)

    @patch("llm_service._call_gemini_api")
    def test_generate_meat_advice_fresh_no_warning(self, mock_call):
        mock_call.return_value = "Daging segar dalam kondisi prima untuk dimasak."
        with patch.dict(os.environ, {"GEMINI_API_KEY": "AIzaSyMockKey"}, clear=False):
            req = MeatAdviceRequest(label="fresh", confidence=0.95, meat_type="Daging Sapi")
            res = generate_meat_advice(req)

            self.assertEqual(res.status, "success")
            self.assertEqual(res.label, "fresh")
            self.assertIsNone(res.safety_warning)

    @patch("urllib.request.urlopen")
    def test_call_gemini_api_http_success_skips_thought_parts(self, mock_urlopen):
        mock_response = MagicMock()
        mock_response.getcode.return_value = 200
        mock_response.read.return_value = json.dumps({
            "candidates": [
                {
                    "content": {
                        "parts": [
                            {"text": "internal thought", "thought": True},
                            {"text": "Saran dari model Gemini."},
                        ]
                    }
                }
            ]
        }).encode("utf-8")
        mock_urlopen.return_value.__enter__.return_value = mock_response

        content = _call_gemini_api("AIzaSyKey", "gemini-2.5-flash", "Test prompt")
        self.assertEqual(content, "Saran dari model Gemini.")

        req_obj = mock_urlopen.call_args[0][0]
        self.assertIn("/models/gemini-2.5-flash:generateContent", req_obj.full_url)
        self.assertEqual(req_obj.get_header("X-goog-api-key"), "AIzaSyKey")
        sent_body = json.loads(req_obj.data.decode("utf-8"))
        self.assertIn("systemInstruction", sent_body)
        self.assertEqual(sent_body["contents"][0]["parts"][0]["text"], "Test prompt")

    @patch("urllib.request.urlopen")
    def test_call_gemini_api_handles_rate_limit_429(self, mock_urlopen):
        fp = io.BytesIO(b'{"error": {"message": "Quota exceeded"}}')
        mock_urlopen.side_effect = urllib.error.HTTPError(
            url="https://generativelanguage.googleapis.com",
            code=429,
            msg="Too Many Requests",
            hdrs={},
            fp=fp,
        )

        with self.assertRaises(HTTPException) as ctx:
            _call_gemini_api("AIzaSyKey", "gemini-2.5-flash", "Test prompt")
        self.assertEqual(ctx.exception.status_code, 429)

    @patch("urllib.request.urlopen")
    def test_call_gemini_api_handles_invalid_key_400_and_403(self, mock_urlopen):
        fp400 = io.BytesIO(b'{"error": {"status": "INVALID_ARGUMENT", "message": "API key not valid."}}')
        mock_urlopen.side_effect = urllib.error.HTTPError(
            url="https://generativelanguage.googleapis.com",
            code=400,
            msg="Bad Request",
            hdrs={},
            fp=fp400,
        )
        with self.assertRaises(HTTPException) as ctx400:
            _call_gemini_api("bad_key", "gemini-2.5-flash", "Test prompt")
        self.assertEqual(ctx400.exception.status_code, 502)

        fp403 = io.BytesIO(b'{"error": {"status": "PERMISSION_DENIED"}}')
        mock_urlopen.side_effect = urllib.error.HTTPError(
            url="https://generativelanguage.googleapis.com",
            code=403,
            msg="Forbidden",
            hdrs={},
            fp=fp403,
        )
        with self.assertRaises(HTTPException) as ctx403:
            _call_gemini_api("bad_key", "gemini-2.5-flash", "Test prompt")
        self.assertEqual(ctx403.exception.status_code, 502)

    @patch("urllib.request.urlopen")
    def test_call_gemini_api_handles_timeout(self, mock_urlopen):
        mock_urlopen.side_effect = TimeoutError("timed out")
        with self.assertRaises(HTTPException) as ctx:
            _call_gemini_api("AIzaSyKey", "gemini-2.5-flash", "Test prompt")
        self.assertEqual(ctx.exception.status_code, 504)


if __name__ == "__main__":
    unittest.main()

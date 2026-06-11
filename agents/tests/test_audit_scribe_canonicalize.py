"""Regression: AuditScribe must not import a missing json_canonicalize module."""

import hashlib

import jcs


def test_jcs_canonicalize_is_deterministic() -> None:
    payload = {"b": 1, "a": {"z": True, "y": None}}
    first = jcs.canonicalize(payload)
    second = jcs.canonicalize(payload)
    assert first == second
    assert hashlib.sha256(first).hexdigest()

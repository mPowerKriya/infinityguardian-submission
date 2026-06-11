"""
AuditScribe — cryptographic signing tool for the agent runtime.

Every agent that takes a side-effect action MUST call sign_action. No exceptions.
Uses Cloud KMS ECDSA P-256 / SHA-256 for signing, GCS for append-only storage,
and Supabase for the signed_receipts table.

Exposed as a Google ADK FunctionTool via get_audit_scribe_tool().
"""

from __future__ import annotations

import hashlib
import json
import logging
from datetime import datetime
from typing import Any

from agents.core.schemas import SignedReceipt

logger = logging.getLogger("agents.tools.audit_scribe")


class AuditScribe:
    """Cross-cutting audit tool for cryptographic action signing."""

    def __init__(
        self,
        kms_key_name: str,
        gcs_bucket: str,
        supabase_client,
    ):
        """
        Args:
            kms_key_name: Full KMS key version path, e.g.
                projects/{p}/locations/{l}/keyRings/{r}/cryptoKeys/{k}/cryptoKeyVersions/{v}
            gcs_bucket: GCS bucket name for append-only receipt storage.
            supabase_client: Supabase client with service-role key.
        """
        self.kms_key_name = kms_key_name
        self.gcs_bucket = gcs_bucket
        self.supabase = supabase_client
        self._kms_client = None
        self._gcs_client = None

    def _get_kms_client(self):
        """Lazy-init KMS client."""
        if self._kms_client is None:
            try:
                from google.cloud import kms

                self._kms_client = kms.KeyManagementServiceClient()
            except Exception as exc:
                logger.warning("KMS client unavailable: %s", exc)
        return self._kms_client

    def _get_gcs_client(self):
        """Lazy-init GCS client."""
        if self._gcs_client is None:
            try:
                from google.cloud import storage

                self._gcs_client = storage.Client()
            except Exception as exc:
                logger.warning("GCS client unavailable: %s", exc)
        return self._gcs_client

    async def sign_action(
        self,
        run_id: str,
        sequence: int,
        agent_name: str,
        agent_version: str,
        agent_card_hash: str,
        tool_name: str,
        target: str,
        payload: dict[str, Any],
        approver: dict[str, Any] | None = None,
    ) -> SignedReceipt:
        """
        Sign an agent action and persist the receipt.

        Steps:
        1. Canonicalize payload with RFC 8785 (JCS) via the jcs package.
        2. Compute SHA-256 digest -> action_payload_digest.
        3. Chain: prior_digest = digest of the previous receipt for this run.
        4. Sign with Cloud KMS asymmetric key.
        5. Build a FLAT SignedReceipt.
        6. Append the receipt JSON to GCS at {run_id}/{sequence:08d}.json.
        7. INSERT into infinity_guardian.signed_receipts and return it.
        """
        import jcs

        # 1. Canonicalize payload (RFC 8785 / JCS)
        canonical = jcs.canonicalize(payload)

        # 2. SHA-256 digest
        digest = hashlib.sha256(canonical).hexdigest()

        # 3. Chain — get prior digest
        prior_digest = await self._get_prior_digest(run_id, sequence)

        # 4. Sign with KMS
        signature = await self._kms_sign(digest)

        # 5. Build flat SignedReceipt
        receipt = SignedReceipt(
            run_id=run_id,
            sequence=sequence,
            agent_name=agent_name,
            agent_version=agent_version,
            agent_card_hash=agent_card_hash,
            action_tool_name=tool_name,
            action_target=target,
            action_payload_digest=digest,
            approver_user_id=approver.get("user_id") if approver else None,
            approver_approved_at=approver.get("approved_at") if approver else None,
            key_version=self.kms_key_name.split("/")[-1] if "/" in self.kms_key_name else "1",
            signature=signature,
            prior_digest=prior_digest,
        )

        # 6. Append to GCS
        await self._store_to_gcs(run_id, sequence, receipt)

        # 7. Persist to Supabase
        await self._persist_receipt(receipt)

        return receipt

    async def _get_prior_digest(self, run_id: str, sequence: int) -> str | None:
        """Get the digest of the previous receipt in the chain."""
        if sequence == 0:
            return None

        try:
            if self.supabase is None:
                return None

            result = (
                self.supabase.schema("infinity_guardian")
                .table("signed_receipts")
                .select("action_payload_digest")
                .eq("run_id", run_id)
                .eq("sequence", sequence - 1)
                .maybe_single()
                .execute()
            )
            if result.data:
                return result.data.get("action_payload_digest")
        except Exception as exc:
            logger.warning("Could not fetch prior digest: %s", exc)
        return None

    async def _kms_sign(self, digest_hex: str) -> str:
        """Sign the digest with Cloud KMS. Falls back to a placeholder if unavailable."""
        import base64

        kms_client = self._get_kms_client()
        if kms_client is None:
            # Fallback for local dev without KMS
            logger.warning("KMS unavailable, using placeholder signature")
            return f"dev-placeholder-sig-{digest_hex[:16]}"

        try:
            digest_bytes = bytes.fromhex(digest_hex)

            from google.cloud.kms import CryptoKeyVersion

            response = kms_client.asymmetric_sign(
                request={
                    "name": self.kms_key_name,
                    "digest": {"sha256": digest_bytes},
                }
            )
            return base64.b64encode(response.signature).decode("utf-8")

        except Exception as exc:
            logger.error("KMS signing failed: %s", exc)
            return f"kms-error-{digest_hex[:16]}"

    async def _store_to_gcs(self, run_id: str, sequence: int, receipt: SignedReceipt) -> None:
        """Append receipt JSON to GCS at {run_id}/{sequence:08d}.json."""
        gcs_client = self._get_gcs_client()
        if gcs_client is None:
            logger.warning("GCS unavailable, skipping receipt storage")
            return

        try:
            bucket = gcs_client.bucket(self.gcs_bucket)
            blob = bucket.blob(f"{run_id}/{sequence:08d}.json")
            blob.upload_from_string(
                receipt.model_dump_json(indent=2),
                content_type="application/json",
            )
            logger.info("Receipt stored: gs://%s/%s/%08d.json", self.gcs_bucket, run_id, sequence)
        except Exception as exc:
            logger.error("GCS storage failed: %s", exc)

    async def _persist_receipt(self, receipt: SignedReceipt) -> None:
        """INSERT the receipt into infinity_guardian.signed_receipts."""
        try:
            if self.supabase is None:
                logger.debug("signed_receipt (no-db): %s seq=%d", receipt.run_id, receipt.sequence)
                return

            row = receipt.model_dump()
            # Remove the Pydantic-generated 'id' if DB will auto-generate it
            row.pop("id", None)

            self.supabase.schema("infinity_guardian").table("signed_receipts").insert(row).execute()

        except Exception as exc:
            logger.error("Failed to persist signed receipt: %s", exc)

    async def verify_signature(self, receipt: SignedReceipt) -> bool:
        """Verify the ECDSA signature on a receipt via the KMS public key."""
        import base64

        kms_client = self._get_kms_client()
        if kms_client is None:
            logger.warning("KMS unavailable for verification")
            return False

        try:
            public_key_response = kms_client.get_public_key(request={"name": self.kms_key_name})
            pem = public_key_response.pem

            # Use cryptography library for verification
            from cryptography.hazmat.primitives import hashes, serialization
            from cryptography.hazmat.primitives.asymmetric import ec, utils

            public_key = serialization.load_pem_public_key(pem.encode("utf-8"))
            signature = base64.b64decode(receipt.signature)
            digest_bytes = bytes.fromhex(receipt.action_payload_digest)

            public_key.verify(signature, digest_bytes, ec.ECDSA(utils.Prehashed(hashes.SHA256())))
            return True

        except Exception as exc:
            logger.error("Signature verification failed: %s", exc)
            return False

    def get_public_key(self) -> str:
        """Return the PEM-encoded public key for browser-side verification."""
        kms_client = self._get_kms_client()
        if kms_client is None:
            return "KMS_UNAVAILABLE"

        try:
            response = kms_client.get_public_key(request={"name": self.kms_key_name})
            return response.pem
        except Exception as exc:
            logger.error("Failed to fetch public key: %s", exc)
            return "KMS_ERROR"

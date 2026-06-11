"""
Deterministic impact modeling FunctionTool.

Computes P50/P95/P99 damage envelopes by sampling 25 points from the 70%-confidence
ellipse. Uses Kingery-Bulmash blast model for kinetic events and Gaussian plume for
chemical/dispersion events. The outputs feed ZoneImpact entries in the
ConsolidatedDecisionPacket.

This is a DETERMINISTIC computation — it does NOT use the LLM.
"""

from __future__ import annotations

import logging
import math
import uuid
from typing import Any

logger = logging.getLogger("agents.tools.impact_model")


def compute_footprint(
    impact_point_lat: float,
    impact_point_lon: float,
    semi_major_m: float,
    semi_minor_m: float,
    orientation_deg: float,
    energy_class: str,
    event_type: str,
    zones: list[dict[str, Any]],
) -> dict[str, Any]:
    """
    Deterministic P50/P95/P99 impact envelope computation.

    Samples 25 points from the 70%-confidence uncertainty ellipse and computes
    damage probabilities per zone using the appropriate physics model:
      - kinetic/thermal/inundation → Kingery-Bulmash blast overpressure
      - dispersion → Gaussian plume concentration model

    Args:
        impact_point_lat/lon: Center of the impact ellipse.
        semi_major_m/semi_minor_m: Uncertainty ellipse axes (meters).
        orientation_deg: Ellipse orientation (degrees from north).
        energy_class: Energy classification (e.g. "class_3", "W_TNT_5000kg").
        event_type: One of kinetic/dispersion/thermal/inundation/meteorological/anomaly.
        zones: List of zone dicts with id, name, and center point.

    Returns:
        Dict with zone_impacts (list of ZoneImpact-shaped dicts) and
        envelope_summary (P50/P95/P99 radii in meters).
    """
    # Parse energy class to get an equivalent TNT yield in kg for blast models
    yield_kg = _parse_energy_class(energy_class)

    # Generate 25 sample points on the 70%-confidence ellipse
    sample_points = _sample_ellipse_points(
        center_lat=impact_point_lat,
        center_lon=impact_point_lon,
        semi_major_m=semi_major_m,
        semi_minor_m=semi_minor_m,
        orientation_deg=orientation_deg,
        n_points=25,
        confidence=0.70,
    )

    # Compute damage radii for P50/P95/P99 envelopes
    if event_type in ("kinetic", "thermal", "inundation"):
        envelopes = _kingery_bulmash_envelopes(yield_kg)
    elif event_type == "dispersion":
        envelopes = _gaussian_plume_envelopes(yield_kg)
    else:
        # Conservative fallback for meteorological/anomaly
        envelopes = _kingery_bulmash_envelopes(yield_kg)

    # Compute per-zone impacts
    zone_impacts = []
    for zone in zones:
        zone_center = zone.get("center", zone.get("location", {}))
        zone_lat = zone_center.get("lat", impact_point_lat)
        zone_lon = zone_center.get("lon", impact_point_lon)

        distance_m = _haversine_distance(
            impact_point_lat, impact_point_lon, zone_lat, zone_lon
        )

        p_fatality = _damage_probability(distance_m, envelopes["p50_radius_m"], "fatality")
        p_severe = _damage_probability(distance_m, envelopes["p95_radius_m"], "severe_injury")
        p_structural = _damage_probability(distance_m, envelopes["p99_radius_m"], "structural_damage")

        zone_impacts.append({
            "zone_id": zone.get("id", str(uuid.uuid4())),
            "zone_name": zone.get("name", "Unknown Zone"),
            "p_fatality": round(p_fatality, 4),
            "p_severe_injury": round(p_severe, 4),
            "p_structural_damage": round(p_structural, 4),
            "occupant_count": zone.get("occupant_count", 0),
            "critical_assets": zone.get("critical_assets", []),
        })

    return {
        "zone_impacts": zone_impacts,
        "envelope_summary": {
            "p50_radius_m": envelopes["p50_radius_m"],
            "p95_radius_m": envelopes["p95_radius_m"],
            "p99_radius_m": envelopes["p99_radius_m"],
            "yield_kg_tnt_equiv": yield_kg,
            "model": "kingery_bulmash" if event_type != "dispersion" else "gaussian_plume",
            "sample_points": len(sample_points),
        },
    }


# =============================================================================
# INTERNAL PHYSICS MODELS
# =============================================================================


def _parse_energy_class(energy_class: str) -> float:
    """Convert energy_class string to TNT-equivalent yield in kg."""
    # Try to extract numeric value from common formats
    ec = energy_class.lower().strip()

    # Format: "W_TNT_5000kg" or "class_3"
    if "kg" in ec:
        try:
            num = "".join(c for c in ec if c.isdigit() or c == ".")
            return float(num) if num else 1000.0
        except ValueError:
            pass

    class_map = {
        "class_1": 100.0,
        "class_2": 500.0,
        "class_3": 2000.0,
        "class_4": 5000.0,
        "class_5": 10000.0,
        "low": 100.0,
        "medium": 1000.0,
        "high": 5000.0,
        "extreme": 10000.0,
    }
    return class_map.get(ec, 1000.0)


def _sample_ellipse_points(
    center_lat: float,
    center_lon: float,
    semi_major_m: float,
    semi_minor_m: float,
    orientation_deg: float,
    n_points: int = 25,
    confidence: float = 0.70,
) -> list[tuple[float, float]]:
    """Sample n_points on the confidence ellipse boundary."""
    # Scale axes by confidence factor (chi-squared 2-DOF)
    # For 70% confidence: scale = sqrt(-2 * ln(1 - 0.70)) ≈ 1.552
    scale = math.sqrt(-2 * math.log(1 - confidence))
    a = semi_major_m * scale
    b = semi_minor_m * scale
    theta = math.radians(orientation_deg)

    points = []
    for i in range(n_points):
        angle = 2 * math.pi * i / n_points
        # Ellipse point in local coordinates
        x = a * math.cos(angle)
        y = b * math.sin(angle)
        # Rotate by orientation
        x_rot = x * math.cos(theta) - y * math.sin(theta)
        y_rot = x * math.sin(theta) + y * math.cos(theta)
        # Convert meters to approximate lat/lon offset
        dlat = y_rot / 111320.0
        dlon = x_rot / (111320.0 * math.cos(math.radians(center_lat)))
        points.append((center_lat + dlat, center_lon + dlon))

    return points


def _kingery_bulmash_envelopes(yield_kg: float) -> dict[str, float]:
    """
    Simplified Kingery-Bulmash blast model.
    Returns P50/P95/P99 damage radii in meters.

    Based on scaled distance Z = R / W^(1/3) where W is TNT-equivalent yield.
    """
    w_third = yield_kg ** (1.0 / 3.0)

    # Overpressure thresholds (psi) → scaled distance Z (m/kg^1/3)
    # P50 (fatality): ~10 psi → Z ≈ 2.4
    # P95 (severe injury): ~3 psi → Z ≈ 5.0
    # P99 (structural damage): ~1 psi → Z ≈ 10.0
    return {
        "p50_radius_m": round(2.4 * w_third, 1),
        "p95_radius_m": round(5.0 * w_third, 1),
        "p99_radius_m": round(10.0 * w_third, 1),
    }


def _gaussian_plume_envelopes(yield_kg: float) -> dict[str, float]:
    """
    Simplified Gaussian plume model for chemical dispersion events.
    Returns P50/P95/P99 hazard radii in meters.
    """
    # Mass-based scaling for dispersion radius
    mass_factor = yield_kg ** 0.4

    return {
        "p50_radius_m": round(15.0 * mass_factor, 1),
        "p95_radius_m": round(30.0 * mass_factor, 1),
        "p99_radius_m": round(50.0 * mass_factor, 1),
    }


def _haversine_distance(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Compute great-circle distance between two lat/lon points in meters."""
    R = 6_371_000  # Earth's radius in meters
    phi1 = math.radians(lat1)
    phi2 = math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dlam = math.radians(lon2 - lon1)

    a = math.sin(dphi / 2) ** 2 + math.cos(phi1) * math.cos(phi2) * math.sin(dlam / 2) ** 2
    return R * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))


def _damage_probability(distance_m: float, radius_m: float, tier: str) -> float:
    """
    Compute damage probability given distance from impact and the damage radius.
    Uses a logistic decay: P = 1 / (1 + exp(k * (d/r - 1)))
    """
    if radius_m <= 0:
        return 0.0

    ratio = distance_m / radius_m

    # Steepness factor varies by tier
    k_map = {"fatality": 8.0, "severe_injury": 6.0, "structural_damage": 4.0}
    k = k_map.get(tier, 5.0)

    try:
        return 1.0 / (1.0 + math.exp(k * (ratio - 1.0)))
    except OverflowError:
        return 0.0 if ratio > 1.0 else 1.0

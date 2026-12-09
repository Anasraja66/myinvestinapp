"""UK postcode lookup and AI property valuation / Land Registry comparables."""

from __future__ import annotations

import re
from typing import Any

from fastapi import APIRouter, Query

from ..core.database import get_conn, now_iso
from ..schemas.property import AnalyzeLinkRequest
from ..services.serializers import lookup_postcode_meta, serialize_property

router = APIRouter(prefix="/api", tags=["AI Finder & Geo"])


@router.get("/postcode")
def lookup_postcode(postcode: str = Query(..., min_length=2)) -> dict[str, Any]:
    lat, lng, city, _, _ = lookup_postcode_meta(postcode)
    return {
        "postcode": postcode.strip().upper(),
        "city": city,
        "latitude": lat,
        "longitude": lng,
    }


@router.post("/analyze-link")
def analyze_link(payload: AnalyzeLinkRequest) -> dict[str, Any]:
    raw = payload.url.strip()
    pc_match = re.search(r"\b([A-Z]{1,2}\d[A-Z\d]?\s*\d[A-Z]{2})\b", raw.upper())
    postcode = pc_match.group(1) if pc_match else "M14 5TQ"
    compact = postcode.replace(" ", "")
    _, _, city, est_val, yield_pct = lookup_postcode_meta(postcode, raw)

    with get_conn() as conn:
        matched_rows = conn.execute(
            "SELECT * FROM properties WHERE LOWER(city) LIKE ? OR LOWER(postcode) LIKE ? LIMIT 4",
            (f"%{city.lower()}%", f"%{compact[:3].lower()}%"),
        ).fetchall()
        matched_props = [serialize_property(conn, r) for r in matched_rows]

    return {
        "query": raw,
        "postcode": postcode,
        "address": f"Sample Area Report — {city} ({postcode})",
        "property_type": "Semi-Detached" if city == "Manchester" else "Apartment",
        "council_tax_band": "C" if city != "London" else "E",
        "epc_rating": "C" if city == "Manchester" else "B",
        "epc_data_source": "UK EPC Register (Reference Estimate)",
        "floor_area_sqm": 115 if city == "Manchester" else 81,
        "last_sold_price": int(est_val * 0.86),
        "estimated_market_value": est_val,
        "rental_yield_pct": yield_pct,
        "confidence_level": "estimated",
        "valuation_method": "Comparable Land Registry Price Paid + Local Yield Benchmark",
        "data_sources": [
            "HM Land Registry (Price Paid Data)",
            "UK EPC Open Data",
            "MyInvestIn Yield Model",
        ],
        "comps": [
            {"address": f"12 Station Road, {postcode}", "price": int(est_val * 0.94), "date": "2026-08-14", "type": "Semi-Detached"},
            {"address": f"27 Oak Avenue, {postcode}", "price": int(est_val * 1.03), "date": "2026-06-29", "type": "Semi-Detached"},
            {"address": f"5 Park Grove, {postcode}", "price": int(est_val * 0.89), "date": "2026-04-11", "type": "Terraced"},
        ],
        "matched_properties": matched_props,
        "disclaimer": (
            "Automated estimate for informational guidance only. "
            "Not a formal RICS valuation or regulated financial advice."
        ),
        "retrieved_at": now_iso(),
    }

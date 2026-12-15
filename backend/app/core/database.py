"""SQLite connection management, schema DDL, and initial seed data."""

from __future__ import annotations

import json
import sqlite3
import uuid
from contextlib import contextmanager
from datetime import datetime, timezone
from typing import Iterator

from .config import get_db_path, get_media_dir


@contextmanager
def get_conn() -> Iterator[sqlite3.Connection]:
    """Yield a SQLite connection with row factory and foreign keys enabled."""
    db_path = get_db_path()
    db_path.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(str(db_path), check_same_thread=False)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON;")
    try:
        yield conn
        conn.commit()
    finally:
        conn.close()


def now_iso() -> str:
    """Return UTC ISO-8601 timestamp string."""
    return datetime.now(timezone.utc).isoformat()


def init_db() -> None:
    """Create database tables if needed and seed initial data when empty."""
    media_dir = get_media_dir()
    media_dir.mkdir(parents=True, exist_ok=True)
    (media_dir / "properties").mkdir(parents=True, exist_ok=True)
    (media_dir / "evidence").mkdir(parents=True, exist_ok=True)

    with get_conn() as conn:
        conn.executescript(
            """
            CREATE TABLE IF NOT EXISTS users (
                id TEXT PRIMARY KEY,
                firebase_uid TEXT UNIQUE,
                email TEXT UNIQUE NOT NULL,
                password_hash TEXT NOT NULL,
                name TEXT NOT NULL,
                phone TEXT DEFAULT '',
                role TEXT NOT NULL DEFAULT 'buyer',
                company_name TEXT DEFAULT '',
                avatar_url TEXT DEFAULT '',
                agency_name TEXT DEFAULT '',
                agency_logo_url TEXT DEFAULT '',
                agency_website TEXT DEFAULT '',
                agent_license_no TEXT DEFAULT '',
                agent_bio TEXT DEFAULT '',
                agent_rating REAL DEFAULT 4.8,
                total_listings INTEGER DEFAULT 0,
                agent_verified INTEGER DEFAULT 0,
                proof_verified INTEGER DEFAULT 0,
                subscription_status TEXT DEFAULT 'free',
                subscription_plan TEXT DEFAULT 'starter',
                is_active INTEGER DEFAULT 1,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS properties (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                owner_id TEXT NOT NULL,
                title TEXT NOT NULL,
                description TEXT NOT NULL,
                address TEXT NOT NULL,
                postcode TEXT NOT NULL,
                city TEXT NOT NULL,
                area TEXT DEFAULT '',
                price REAL NOT NULL,
                currency TEXT NOT NULL DEFAULT 'GBP',
                listing_intent TEXT NOT NULL DEFAULT 'sale',
                tenancy_duration_months INTEGER,
                council_tax_band TEXT DEFAULT '',
                epc_rating TEXT DEFAULT '',
                tenure TEXT DEFAULT '',
                type TEXT NOT NULL DEFAULT 'Apartment',
                bedrooms INTEGER NOT NULL DEFAULT 1,
                bathrooms INTEGER NOT NULL DEFAULT 1,
                is_available INTEGER NOT NULL DEFAULT 1,
                is_approved INTEGER NOT NULL DEFAULT 1,
                is_featured INTEGER NOT NULL DEFAULT 0,
                rating REAL DEFAULT 4.7,
                review_count INTEGER DEFAULT 0,
                latitude REAL,
                longitude REAL,
                sourcing_tags_json TEXT NOT NULL DEFAULT '[]',
                features_json TEXT NOT NULL DEFAULT '{}',
                status TEXT NOT NULL DEFAULT 'live',
                created_at TEXT NOT NULL,
                FOREIGN KEY (owner_id) REFERENCES users(id) ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS property_images (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                property_id INTEGER NOT NULL,
                url TEXT NOT NULL,
                caption TEXT DEFAULT '',
                media_type TEXT NOT NULL DEFAULT 'image',
                created_at TEXT NOT NULL,
                FOREIGN KEY (property_id) REFERENCES properties(id) ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS saved_properties (
                user_id TEXT NOT NULL,
                property_id INTEGER NOT NULL,
                created_at TEXT NOT NULL,
                PRIMARY KEY (user_id, property_id),
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
                FOREIGN KEY (property_id) REFERENCES properties(id) ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS inquiries (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                lead_id TEXT UNIQUE NOT NULL,
                property_id INTEGER NOT NULL,
                user_id TEXT,
                buyer_name TEXT NOT NULL,
                buyer_phone TEXT NOT NULL,
                buyer_email TEXT,
                message TEXT NOT NULL,
                contact_preference TEXT NOT NULL DEFAULT 'call',
                status TEXT NOT NULL DEFAULT 'new',
                reply_text TEXT DEFAULT '',
                created_at TEXT NOT NULL,
                FOREIGN KEY (property_id) REFERENCES properties(id) ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS reports (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                reference TEXT UNIQUE NOT NULL,
                property_id INTEGER NOT NULL,
                reason TEXT NOT NULL,
                created_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS listing_evidence (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                reference TEXT UNIQUE NOT NULL,
                property_id INTEGER NOT NULL,
                user_id TEXT NOT NULL,
                filename TEXT NOT NULL,
                file_path TEXT NOT NULL,
                created_at TEXT NOT NULL,
                FOREIGN KEY (property_id) REFERENCES properties(id) ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS notifications (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id TEXT,
                category TEXT NOT NULL DEFAULT 'alert',
                title TEXT NOT NULL,
                subtitle TEXT NOT NULL,
                is_read INTEGER NOT NULL DEFAULT 0,
                created_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS waitlist (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                email TEXT UNIQUE NOT NULL,
                consent INTEGER NOT NULL DEFAULT 1,
                created_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS password_resets (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id TEXT NOT NULL,
                code_hash TEXT NOT NULL,
                expires_at TEXT NOT NULL,
                used INTEGER NOT NULL DEFAULT 0,
                created_at TEXT NOT NULL,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS email_alerts (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id TEXT UNIQUE NOT NULL,
                city TEXT NOT NULL DEFAULT 'London',
                listing_intent TEXT NOT NULL DEFAULT 'sale',
                max_price REAL,
                min_bedrooms INTEGER NOT NULL DEFAULT 0,
                frequency TEXT NOT NULL DEFAULT 'daily',
                unsubscribe_token TEXT UNIQUE NOT NULL,
                last_sent_at TEXT,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL,
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
            );

            CREATE TABLE IF NOT EXISTS email_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                user_id TEXT,
                to_email TEXT NOT NULL,
                email_type TEXT NOT NULL,
                subject TEXT NOT NULL,
                status TEXT NOT NULL,
                detail TEXT DEFAULT '',
                created_at TEXT NOT NULL
            );
            """
        )
        existing = conn.execute("SELECT COUNT(*) AS cnt FROM properties").fetchone()["cnt"]
        if existing == 0:
            _seed_data(conn)
        _ensure_admin_user(conn)
        _ensure_dubai_rental(conn)


def _ensure_dubai_rental(conn: sqlite3.Connection) -> None:
    """Ensure at least one approved Dubai rental listing exists for Dubai + Rent filtering."""
    has_dubai_rent = conn.execute(
        "SELECT id FROM properties WHERE LOWER(city) LIKE '%dubai%' AND listing_intent = 'rent'"
    ).fetchone()
    if has_dubai_rent:
        return
    agent = conn.execute("SELECT id FROM users WHERE role = 'agent' LIMIT 1").fetchone()
    if not agent:
        return
    ts = now_iso()
    cur = conn.execute(
        """
        INSERT INTO properties (
            owner_id, title, description, address, postcode, city, area,
            price, currency, listing_intent, tenancy_duration_months,
            council_tax_band, epc_rating, tenure, type, bedrooms, bathrooms,
            is_available, is_approved, is_featured, latitude, longitude,
            sourcing_tags_json, features_json, status, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'GBP', 'rent', 12, 'N/A', 'A', 'Assured Tenancy',
                  'Apartment', 1, 2, 1, 1, 1, 25.1972, 55.2744, ?, ?, 'live', ?)
        """,
        (
            agent["id"],
            "1 Bed Burj View Apartment to Rent — Downtown Dubai",
            "Fully furnished luxury 1-bedroom residence steps from Dubai Mall and Metro with pool & gym.",
            "Boulevard Point Tower",
            "DXB-DTN",
            "Dubai",
            "Downtown Dubai, UAE",
            2900.0,
            json.dumps(["Furnished", "Burj View"]),
            json.dumps({"price_qualifier": "pcm", "size_sqft": 845, "ai_deal_score": 89, "amenities": ["Pool", "Gym", "Concierge"]}),
            ts,
        ),
    )
    conn.execute(
        "INSERT INTO property_images (property_id, url, caption, media_type, created_at) VALUES (?, ?, 'Photo 1', 'image', ?)",
        (cur.lastrowid, "https://images.unsplash.com/photo-1512453979798-5ea266f8880c?w=1200", ts),
    )


def _ensure_admin_user(conn: sqlite3.Connection) -> None:
    """Ensure the seeded platform admin account exists."""
    from .security import hash_password

    if conn.execute("SELECT id FROM users WHERE email = 'admin@myinvestin.co.uk'").fetchone():
        return
    ts = now_iso()
    conn.execute(
        """
        INSERT INTO users (
            id, firebase_uid, email, password_hash, name, phone, role,
            company_name, agent_verified, proof_verified,
            subscription_status, subscription_plan, is_active, created_at, updated_at
        ) VALUES (?, 'fb_admin_001', 'admin@myinvestin.co.uk', ?, 'Platform Admin', '+44 20 7946 0000',
                  'admin', 'MyInvestIn HQ', 1, 1, 'active', 'pro', 1, ?, ?)
        """,
        (str(uuid.uuid4()), hash_password("Admin2026!"), ts, ts),
    )


def _seed_data(conn: sqlite3.Connection) -> None:
    """Populate demo users, UK & Dubai properties, inquiries, and notifications."""
    from .security import hash_password

    ts = now_iso()
    agent_id = str(uuid.uuid4())
    owner_id = str(uuid.uuid4())
    buyer_id = str(uuid.uuid4())

    conn.executemany(
        """
        INSERT INTO users (
            id, firebase_uid, email, password_hash, name, phone, role,
            company_name, avatar_url, agency_name, agency_logo_url,
            agency_website, agent_license_no, agent_bio, agent_rating,
            total_listings, agent_verified, proof_verified,
            subscription_status, subscription_plan, is_active,
            created_at, updated_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """,
        [
            (
                agent_id, "fb_agent_001", "agent@myinvestin.co.uk", hash_password("Invest2026!"),
                "Asif Sohaib", "+44 20 7946 0192", "agent", "MyInvestIn Partner Estates",
                "", "MyInvestIn Partner Estates", "", "https://myinvestin.co.uk",
                "UK-ARL-88421", "Specialist UK BMV & high-yield sourcing.", 4.9, 5, 1, 1,
                "active", "business", 1, ts, ts,
            ),
            (
                owner_id, "fb_owner_001", "owner@myinvestin.co.uk", hash_password("Invest2026!"),
                "Sarah Jenkins", "+44 161 496 0411", "owner", "", "", "", "", "", "",
                "Private residential landlord in Greater Manchester.", 4.8, 2, 0, 1,
                "free", "starter", 1, ts, ts,
            ),
            (
                buyer_id, "fb_buyer_001", "investor@myinvestin.co.uk", hash_password("Invest2026!"),
                "Anas Raja", "+44 7700 900123", "buyer", "", "", "", "", "", "",
                "UK & Dubai property investor.", 5.0, 0, 0, 0,
                "active", "business", 1, ts, ts,
            ),
        ],
    )

    seed_properties = [
        {
            "owner_id": agent_id,
            "title": "Modern 2 Bed Riverside Apartment",
            "description": "Well-presented 2-bed apartment in Canary Wharf with concierge, balcony, and Elizabeth Line access.",
            "address": "14 Harbour Exchange Square",
            "postcode": "E14 9GE",
            "city": "London",
            "area": "Canary Wharf, London",
            "price": 725000.0,
            "listing_intent": "sale",
            "council_tax_band": "E",
            "epc_rating": "B",
            "tenure": "Leasehold (985 years remaining)",
            "type": "Apartment",
            "bedrooms": 2,
            "bathrooms": 2,
            "is_featured": 1,
            "latitude": 51.5007,
            "longitude": -0.0185,
            "sourcing_tags": ["High Yield", "Chain Free", "BMV Opportunity"],
            "features": {
                "price_qualifier": "Guide Price", "size_sqft": 872,
                "est_price": 765000, "estimated_rent": 3150, "yield": 5.2,
                "gross_yield": 5.2, "ai_deal_score": 92,
                "amenities": ["Balcony", "24/7 Concierge", "Gym", "Bike Storage"],
            },
            "images": [
                "https://images.unsplash.com/photo-1600607687939-ce8a6c25118c?w=1200",
                "https://images.unsplash.com/photo-1600566753376-12c8ab7fb75b?w=1200",
            ],
        },
        {
            "owner_id": owner_id,
            "title": "3 Bed Red-Brick Family Semi-Detached",
            "description": "Below Market Value 3-bedroom semi in Fallowfield, Manchester with garden, driveway, and strong yield.",
            "address": "48 Birchfields Road",
            "postcode": "M14 5TQ",
            "city": "Manchester",
            "area": "Greater Manchester",
            "price": 325000.0,
            "listing_intent": "sale",
            "council_tax_band": "C",
            "epc_rating": "C",
            "tenure": "Freehold",
            "type": "Semi-Detached",
            "bedrooms": 3,
            "bathrooms": 2,
            "is_featured": 1,
            "latitude": 53.4521,
            "longitude": -2.2165,
            "sourcing_tags": ["BMV 11%", "Freehold", "High Demand"],
            "features": {
                "price_qualifier": "Offers Over", "size_sqft": 1240,
                "est_price": 365000, "estimated_rent": 1850, "yield": 6.8,
                "gross_yield": 6.8, "ai_deal_score": 94,
                "amenities": ["Private Garden", "Driveway Parking", "Double Glazing"],
            },
            "images": [
                "https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=1200",
                "https://images.unsplash.com/photo-1600573472591-ee6b68d14c68?w=1200",
            ],
        },
        {
            "owner_id": agent_id,
            "title": "Contemporary 2 Bed City Centre Flat",
            "description": "Newly refurbished 2-bed flat near Manchester Piccadilly for turnkey buy-to-let rental income.",
            "address": "22 Dale Street",
            "postcode": "M1 1EZ",
            "city": "Manchester",
            "area": "Northern Quarter, Manchester",
            "price": 280000.0,
            "listing_intent": "sale",
            "council_tax_band": "C",
            "epc_rating": "B",
            "tenure": "Leasehold (240 years)",
            "type": "Apartment",
            "bedrooms": 2,
            "bathrooms": 2,
            "is_featured": 1,
            "latitude": 53.4808,
            "longitude": -2.2341,
            "sourcing_tags": ["Turnkey", "City Centre"],
            "features": {
                "price_qualifier": "Guide Price", "size_sqft": 790,
                "est_price": 302000, "estimated_rent": 1550, "yield": 6.6,
                "gross_yield": 6.6, "ai_deal_score": 88,
                "amenities": ["Lift Access", "Video Entry", "Balcony"],
            },
            "images": [
                "https://images.unsplash.com/photo-1545324418-cc1a3fa10c00?w=1200",
                "https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?w=1200",
            ],
        },
        {
            "owner_id": agent_id,
            "title": "Waterfront 3 Bed Residence — Baltic Triangle",
            "description": "Spacious modern townhouse near Liverpool waterfront with strong capital growth outlook.",
            "address": "9 Jamaica Street",
            "postcode": "L1 0AF",
            "city": "Liverpool",
            "area": "Baltic Triangle, Liverpool",
            "price": 495000.0,
            "listing_intent": "sale",
            "council_tax_band": "D",
            "epc_rating": "B",
            "tenure": "Freehold",
            "type": "Terraced",
            "bedrooms": 3,
            "bathrooms": 2,
            "is_featured": 1,
            "latitude": 53.3958,
            "longitude": -2.9818,
            "sourcing_tags": ["Waterfront", "Freehold"],
            "features": {
                "price_qualifier": "Asking Price", "size_sqft": 1350,
                "est_price": 520000, "estimated_rent": 2450, "yield": 5.9,
                "gross_yield": 5.9, "ai_deal_score": 86,
                "amenities": ["Roof Terrace", "Covered Parking", "Solar Panels"],
            },
            "images": [
                "https://images.unsplash.com/photo-1600607687920-4e2a09cf159d?w=1200",
                "https://images.unsplash.com/photo-1600585154363-67eb9e2e2099?w=1200",
            ],
        },
        {
            "owner_id": agent_id,
            "title": "Executive 2 Bed Marina View Apartment",
            "description": "Luxury waterfront residence in Dubai Marina with marina views, pool, gym, and RERA Trakheesi compliance.",
            "address": "Marina Gate Tower 2",
            "postcode": "DXB-MARINA",
            "city": "Dubai",
            "area": "Dubai Marina, UAE",
            "price": 680000.0,
            "listing_intent": "sale",
            "council_tax_band": "N/A",
            "epc_rating": "A",
            "tenure": "Freehold",
            "type": "Apartment",
            "bedrooms": 2,
            "bathrooms": 2,
            "is_featured": 1,
            "latitude": 25.0888,
            "longitude": 55.1462,
            "sourcing_tags": ["Tax Free Yield", "Trakheesi Verified"],
            "features": {
                "price_qualifier": "Guide Price", "size_sqft": 1150,
                "est_price": 720000, "estimated_rent": 4300, "yield": 7.6,
                "gross_yield": 7.6, "ai_deal_score": 91, "trakheesi_permit": "TRK-2026-4419",
                "amenities": ["Swimming Pool", "Gym", "24/7 Security", "Valet Parking"],
            },
            "images": [
                "https://images.unsplash.com/photo-1512917774080-9991f1c4c750?w=1200",
                "https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?w=1200",
            ],
        },
        {
            "owner_id": owner_id,
            "title": "Modern 2 Bed Penthouse to Rent — Deansgate",
            "description": "Furnished 2-bed apartment available for immediate long-term let with skyline views.",
            "address": "101 Deansgate",
            "postcode": "M3 2BQ",
            "city": "Manchester",
            "area": "Deansgate, Manchester",
            "price": 1750.0,
            "listing_intent": "rent",
            "council_tax_band": "D",
            "epc_rating": "B",
            "tenure": "Assured Shorthold Tenancy",
            "type": "Apartment",
            "bedrooms": 2,
            "bathrooms": 2,
            "is_featured": 1,
            "latitude": 53.4794,
            "longitude": -2.2484,
            "sourcing_tags": ["Furnished", "Available Now"],
            "features": {
                "price_qualifier": "pcm", "size_sqft": 860, "ai_deal_score": 85,
                "amenities": ["Concierge", "Co-working Lounge", "Gym", "Balcony"],
            },
            "images": [
                "https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?w=1200",
                "https://images.unsplash.com/photo-1522708323590-d24dbb6b0267?w=1200",
            ],
        },
        {
            "owner_id": agent_id,
            "title": "1 Bed Luxury Flat to Rent — Kensington",
            "description": "Refined 1-bed residence moments from High Street Kensington station with courtyard access.",
            "address": "18 Kensington High Street",
            "postcode": "W8 4PT",
            "city": "London",
            "area": "Kensington, London",
            "price": 2650.0,
            "listing_intent": "rent",
            "council_tax_band": "E",
            "epc_rating": "C",
            "tenure": "Assured Shorthold Tenancy",
            "type": "Apartment",
            "bedrooms": 1,
            "bathrooms": 1,
            "is_featured": 0,
            "latitude": 51.5015,
            "longitude": -0.1932,
            "sourcing_tags": ["Prime Central", "Transport Links"],
            "features": {
                "price_qualifier": "pcm", "size_sqft": 615, "ai_deal_score": 83,
                "amenities": ["Courtyard Garden", "Concierge"],
            },
            "images": [
                "https://images.unsplash.com/photo-1505693416388-ac5ce068fe85?w=1200",
            ],
        },
    ]

    for item in seed_properties:
        imgs = item.pop("images")
        cur = conn.execute(
            """
            INSERT INTO properties (
                owner_id, title, description, address, postcode, city, area,
                price, currency, listing_intent, tenancy_duration_months,
                council_tax_band, epc_rating, tenure, type, bedrooms, bathrooms,
                is_available, is_approved, is_featured, latitude, longitude,
                sourcing_tags_json, features_json, status, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'GBP', ?, ?, ?, ?, ?, ?, ?, ?, 1, 1, ?, ?, ?, ?, ?, 'live', ?)
            """,
            (
                item["owner_id"], item["title"], item["description"], item["address"],
                item["postcode"], item["city"], item["area"], item["price"],
                item["listing_intent"], 12 if item["listing_intent"] == "rent" else None,
                item["council_tax_band"], item["epc_rating"], item["tenure"],
                item["type"], item["bedrooms"], item["bathrooms"], item["is_featured"],
                item["latitude"], item["longitude"],
                json.dumps(item["sourcing_tags"]), json.dumps(item["features"]), ts,
            ),
        )
        prop_id = cur.lastrowid
        for idx, url in enumerate(imgs):
            conn.execute(
                "INSERT INTO property_images (property_id, url, caption, media_type, created_at) VALUES (?, ?, ?, 'image', ?)",
                (prop_id, url, f"Photo {idx + 1}", ts),
            )

    conn.execute("INSERT INTO saved_properties (user_id, property_id, created_at) VALUES (?, 2, ?)", (buyer_id, ts))
    conn.execute(
        """
        INSERT INTO inquiries (
            lead_id, property_id, user_id, buyer_name, buyer_phone,
            buyer_email, message, contact_preference, status, reply_text, created_at
        ) VALUES (?, 2, ?, 'Anas Raja', '+44 7700 900123', 'investor@myinvestin.co.uk',
                  'Hi, I would like to arrange a viewing for this Manchester property.',
                  'call', 'replied', 'Viewing slots available Thursday 2pm or Saturday 11am.', ?)
        """,
        (f"LEAD-{uuid.uuid4().hex[:8].upper()}", buyer_id, ts),
    )
    conn.execute(
        """
        INSERT INTO inquiries (
            lead_id, property_id, user_id, buyer_name, buyer_phone,
            buyer_email, message, contact_preference, status, reply_text, created_at
        ) VALUES (?, 1, ?, 'Anas Raja', '+44 7700 900123', 'investor@myinvestin.co.uk',
                  'Could you share the Canary Wharf service charge breakdown and available viewing times?',
                  'call', 'new', '', ?)
        """,
        (f"LEAD-{uuid.uuid4().hex[:8].upper()}", buyer_id, ts),
    )
    conn.executemany(
        "INSERT INTO notifications (user_id, category, title, subtitle, is_read, created_at) VALUES (?, ?, ?, ?, 0, ?)",
        [
            (None, "alert", "New property match", "2 Bed Apartment in London matches your criteria", ts),
            (None, "alert", "Price drop alert", "3 Bed Semi-Detached in Manchester reduced by £10,000", ts),
            (buyer_id, "message", "Enquiry response", "Agent replied to your Manchester viewing request", ts),
        ],
    )

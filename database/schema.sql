-- =========================================================================
-- قاعدة بيانات تطبيق "مُنقذ" للتبرع بالدم والحالات الطارئة (SQLite)
-- Damascus, Syria - Technical Engineering Institute Graduation Project
-- يدعم نظام الصلاحيات (admin / user)
-- =========================================================================

CREATE TABLE IF NOT EXISTS hospitals (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT NOT NULL,
    neighborhood TEXT NOT NULL,
    phone TEXT NOT NULL,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL
);

CREATE TABLE IF NOT EXISTS donors (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name TEXT NOT NULL,
    blood_type TEXT NOT NULL,         -- O-, O+, A-, A+, B-, B+, AB-, AB+
    gender TEXT NOT NULL,             -- 'male' | 'female'
    phone TEXT NOT NULL,
    neighborhood TEXT NOT NULL,
    latitude REAL NOT NULL,
    longitude REAL NOT NULL,
    last_donation_date TEXT,          -- ISO-8601 (YYYY-MM-DD) or NULL if never donated
    is_available INTEGER NOT NULL DEFAULT 1,
    total_donations INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    username TEXT NOT NULL UNIQUE,
    password TEXT NOT NULL,
    full_name TEXT NOT NULL,
    role TEXT NOT NULL,               -- 'admin' | 'user'
    donor_id INTEGER,
    FOREIGN KEY (donor_id) REFERENCES donors(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS blood_requests (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    patient_name TEXT NOT NULL,
    blood_type TEXT NOT NULL,
    units_needed INTEGER NOT NULL DEFAULT 1,
    urgency TEXT NOT NULL,            -- 'critical' | 'urgent' | 'normal'
    hospital_id INTEGER NOT NULL,
    contact_phone TEXT NOT NULL,
    notes TEXT,
    status TEXT NOT NULL DEFAULT 'open', -- 'open' | 'fulfilled' | 'cancelled'
    created_at TEXT NOT NULL,
    FOREIGN KEY (hospital_id) REFERENCES hospitals(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS notifications (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    donor_id INTEGER NOT NULL,
    request_id INTEGER NOT NULL,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    distance_km REAL NOT NULL,
    is_read INTEGER NOT NULL DEFAULT 0,
    response_status TEXT NOT NULL DEFAULT 'pending', -- 'pending' | 'accepted' | 'declined'
    created_at TEXT NOT NULL,
    FOREIGN KEY (donor_id) REFERENCES donors(id) ON DELETE CASCADE,
    FOREIGN KEY (request_id) REFERENCES blood_requests(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS donations (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    donor_id INTEGER NOT NULL,
    hospital_id INTEGER NOT NULL,
    request_id INTEGER,
    donation_date TEXT NOT NULL,
    notes TEXT,
    FOREIGN KEY (donor_id) REFERENCES donors(id) ON DELETE CASCADE,
    FOREIGN KEY (hospital_id) REFERENCES hospitals(id) ON DELETE CASCADE,
    FOREIGN KEY (request_id) REFERENCES blood_requests(id) ON DELETE SET NULL
);

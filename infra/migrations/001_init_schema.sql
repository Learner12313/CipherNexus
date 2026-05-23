-- ── EXTENSIONS ──
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ── SOURCES ──
CREATE TABLE sources (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) NOT NULL UNIQUE,
    type VARCHAR(50) NOT NULL, -- 'api', 'scraper', 'own', 'synthetic'
    base_url TEXT,
    rate_limit_per_day INTEGER,
    last_pulled_at TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT NOW()
);

-- ── DOMAINS ──
CREATE TABLE domains (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) NOT NULL UNIQUE, -- 'sports', 'finance', 'weather', 'news', 'security', 'synthetic'
    description TEXT,
    created_at TIMESTAMP DEFAULT NOW()
);

-- ── ENTITIES ──
CREATE TABLE entities (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(200) NOT NULL,
    domain_id UUID NOT NULL REFERENCES domains(id),
    external_ref VARCHAR(200), -- API-specific ID
    metadata JSONB,
    created_at TIMESTAMP DEFAULT NOW()
);

-- ── EVENTS ──
CREATE TABLE events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    source_id UUID NOT NULL REFERENCES sources(id),
    entity_id UUID REFERENCES entities(id),
    domain_id UUID NOT NULL REFERENCES domains(id),
    event_type VARCHAR(100) NOT NULL,
    value NUMERIC,
    raw_doc_ref VARCHAR(200), -- MongoDB document ID
    sentiment_score NUMERIC(4,3),
    occurred_at TIMESTAMP NOT NULL,
    ingested_at TIMESTAMP DEFAULT NOW()
);

-- ── SECURITY EVENTS ──
CREATE TABLE security_events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    actor VARCHAR(200),
    action VARCHAR(200) NOT NULL,
    severity VARCHAR(20) NOT NULL, -- 'low', 'medium', 'high', 'critical'
    description TEXT,
    chain_tx_hash VARCHAR(200), -- blockchain audit reference
    created_at TIMESTAMP DEFAULT NOW()
);

-- ── ALERTS ──
CREATE TABLE alerts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    security_event_id UUID REFERENCES security_events(id),
    rule_name VARCHAR(200) NOT NULL,
    confidence NUMERIC(4,3),
    resolved BOOLEAN DEFAULT FALSE,
    resolved_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW()
);

-- ── USERS ──
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    username VARCHAR(100) NOT NULL UNIQUE,
    email VARCHAR(200) NOT NULL UNIQUE,
    password_hash VARCHAR(200) NOT NULL,
    role VARCHAR(50) NOT NULL DEFAULT 'analyst', -- 'admin', 'analyst', 'red-team', 'blue-team', 'ctf-player'
    created_at TIMESTAMP DEFAULT NOW()
);

-- ── CTF CHALLENGES ──
CREATE TABLE ctf_challenges (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    zone VARCHAR(50) NOT NULL, -- 'web', 'crypto', 'forensics', 'osint', 'reversing', 'blockchain', 'pwn'
    title VARCHAR(200) NOT NULL,
    description TEXT,
    points INTEGER NOT NULL DEFAULT 100,
    flag_hash VARCHAR(200) NOT NULL, -- stored as keccak256 hash
    chain_challenge_id INTEGER, -- on-chain challenge ID
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT NOW()
);

-- ── CTF SUBMISSIONS ──
CREATE TABLE ctf_submissions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    challenge_id UUID NOT NULL REFERENCES ctf_challenges(id),
    user_id UUID NOT NULL REFERENCES users(id),
    flag_submitted VARCHAR(200) NOT NULL,
    is_correct BOOLEAN NOT NULL,
    submitted_at TIMESTAMP DEFAULT NOW()
);

-- ── INDEXES ──
CREATE INDEX idx_events_domain ON events(domain_id);
CREATE INDEX idx_events_source ON events(source_id);
CREATE INDEX idx_events_occurred ON events(occurred_at DESC);
CREATE INDEX idx_security_events_severity ON security_events(severity);
CREATE INDEX idx_security_events_created ON security_events(created_at DESC);
CREATE INDEX idx_alerts_resolved ON alerts(resolved);
CREATE INDEX idx_ctf_submissions_user ON ctf_submissions(user_id);
CREATE INDEX idx_ctf_submissions_challenge ON ctf_submissions(challenge_id);

-- ── SEED: DOMAINS ──
INSERT INTO domains (name, description) VALUES
('sports',    'Sports match data, standings, player stats'),
('finance',   'Stock prices, indices, market data'),
('weather',   'Forecast and historical weather data'),
('news',      'News headlines and Reddit posts'),
('security',  'Security events, alerts, attack logs'),
('synthetic', 'Simulated behavioral data from own API');

-- ── SEED: SOURCES ──
INSERT INTO sources (name, type, base_url, rate_limit_per_day) VALUES
('football-data.org', 'api',       'https://api.football-data.org/v4', 1000),
('open-meteo',        'api',       'https://api.open-meteo.com/v1',    99999),
('alpha-vantage',     'api',       'https://www.alphavantage.co/query', 25),
('reddit-api',        'scraper',   'https://www.reddit.com',           1000),
('newsapi',           'api',       'https://newsapi.org/v2',           100),
('own-api',           'own',       'http://localhost:8000',            99999),
('synthetic',         'synthetic', NULL,                               99999);
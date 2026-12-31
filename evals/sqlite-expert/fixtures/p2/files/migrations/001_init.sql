CREATE TABLE products (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    price_cents INTEGER NOT NULL
);
CREATE INDEX products_name ON products (name);

CREATE TABLE events (
    id INTEGER PRIMARY KEY,
    created_at TEXT NOT NULL,
    kind TEXT NOT NULL,
    attrs TEXT NOT NULL
);
CREATE INDEX events_created_at ON events (created_at);
CREATE INDEX events_sku ON events (attrs ->> 'sku');

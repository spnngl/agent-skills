CREATE TABLE customers (
    id INTEGER PRIMARY KEY,
    email TEXT NOT NULL,
    name TEXT,
    deleted_at TEXT
);
CREATE UNIQUE INDEX customers_email ON customers (email) WHERE deleted_at IS NULL;

CREATE TABLE coupons (
    code TEXT PRIMARY KEY,
    percent INTEGER NOT NULL CHECK (percent BETWEEN 1 AND 100)
);

CREATE TABLE orders (
    id INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers (id),
    coupon_code TEXT REFERENCES coupons (code),
    carrier_id INTEGER,
    status TEXT NOT NULL CHECK (status IN ('open', 'paid', 'shipped', 'cancelled')),
    total_cents INTEGER NOT NULL DEFAULT 0,
    created_at TEXT NOT NULL
);
CREATE INDEX orders_customer ON orders (customer_id);

CREATE TABLE order_items (
    id INTEGER PRIMARY KEY,
    order_id INTEGER NOT NULL REFERENCES orders (id) ON DELETE CASCADE,
    sku TEXT NOT NULL,
    quantity INTEGER NOT NULL,
    unit_cents INTEGER NOT NULL
);
CREATE TRIGGER order_items_total AFTER INSERT ON order_items
BEGIN
    UPDATE orders SET total_cents = total_cents + new.quantity * new.unit_cents WHERE id = new.order_id;
END;

CREATE TABLE refunds (
    id INTEGER PRIMARY KEY,
    order_id INTEGER NOT NULL REFERENCES orders (id),
    amount_cents INTEGER NOT NULL,
    created_at INTEGER NOT NULL
);

CREATE VIEW open_orders AS
SELECT orders.id, customers.email, orders.total_cents, orders.created_at
FROM orders JOIN customers ON customers.id = orders.customer_id
WHERE orders.status = 'open';

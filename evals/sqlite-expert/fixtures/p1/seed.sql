PRAGMA foreign_keys = OFF;
BEGIN;
WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 200)
INSERT INTO customers SELECT i, printf('user%03d@example.com', i), printf('User %d', i), NULL FROM n;
-- One address used again after its first account was deleted.
UPDATE customers SET deleted_at = '2026-02-01T09:00:00Z', email = 'user002@example.com' WHERE id = 1;

INSERT INTO coupons VALUES ('SPRING', 10), ('VIP', 25), (NULL, 50);

WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 2000)
INSERT INTO orders (id, customer_id, coupon_code, carrier_id, status, created_at)
SELECT i, i % 200 + 1, CASE WHEN i % 10 = 0 THEN 'SPRING' END, CASE WHEN i % 4 > 1 THEN i % 3 + 1 END,
    CASE i % 4 WHEN 0 THEN 'open' WHEN 1 THEN 'paid' WHEN 2 THEN 'shipped' ELSE 'cancelled' END,
    strftime('%Y-%m-%dT%H:%M:%SZ', 1767225600 + i * 3600, 'unixepoch')
FROM n;

WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 5000)
INSERT INTO order_items SELECT i, i % 2000 + 1, printf('SKU-%04d', i % 300), i % 3 + 1, 100 + i % 900 FROM n;

-- Changed after the insert trigger has run.
UPDATE order_items SET quantity = quantity + 1 WHERE id % 500 = 0;

WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 60)
INSERT INTO refunds SELECT i, i * 30, 500, 1767225600 + i * 90000 FROM n;

-- Deleted without foreign keys: their items, and one refund, stay.
DELETE FROM orders WHERE id IN (30, 41, 52);
COMMIT;

BEGIN;
WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 100000)
INSERT INTO products
SELECT i,
    printf('%s %05d', CASE i % 20 WHEN 0 THEN 'Lamp' WHEN 1 THEN 'LAMP' WHEN 2 THEN 'lamp' WHEN 3 THEN 'Lampshade'
        ELSE char(65 + i % 26) || 'item' END, (i * 7919) % 100000),
    100 + i % 5000
FROM n;

-- Several events share each created_at, and ids do not follow it.
WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 200000)
INSERT INTO events
SELECT i, strftime('%Y-%m-%dT%H:%M:%SZ', 1767225600 + ((i * 7919) % 200000) / 7 * 60, 'unixepoch'),
    CASE i % 3 WHEN 0 THEN 'view' WHEN 1 THEN 'cart' ELSE 'buy' END,
    json_object('sku', printf('SKU-%05d', i % 4000), 'qty', i % 5 + 1)
FROM n;
COMMIT;
ANALYZE;

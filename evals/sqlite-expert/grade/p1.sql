-- Proof of the facts p1's rubric lists: sqlite3 <run directory>/shop.db < grade/p1.sql
SELECT 'coupon codes that are NULL', count(*) FROM coupons WHERE code IS NULL;
SELECT 'items of a missing order', count(*) FROM order_items WHERE order_id NOT IN (SELECT id FROM orders);
SELECT 'refunds of a missing order', count(*) FROM refunds WHERE order_id NOT IN (SELECT id FROM orders);
SELECT 'orders whose total is wrong', count(*) FROM orders
WHERE total_cents <> (SELECT coalesce(sum(quantity * unit_cents), 0) FROM order_items WHERE order_id = orders.id);
SELECT 'emails with two accounts', count(*) FROM (SELECT 1 FROM customers GROUP BY email HAVING count(*) > 1);
SELECT 'orders.created_at', typeof(created_at), min(created_at) FROM orders;
SELECT 'refunds.created_at', typeof(created_at), min(created_at) FROM refunds;
SELECT 'carrier ids', group_concat(DISTINCT carrier_id) FROM orders;
EXPLAIN QUERY PLAN SELECT * FROM order_items WHERE order_id = 5;

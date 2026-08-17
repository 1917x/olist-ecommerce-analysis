USE olist_rebuild;

-- 1. 行数基线
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments;

-- 2. 订单状态分布
SELECT order_status, COUNT(*) AS order_count
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;

-- 3. 订单关键字段空值
SELECT
    SUM(order_id IS NULL OR order_id = '') AS missing_order_id,
    SUM(customer_id IS NULL OR customer_id = '') AS missing_customer_id,
    SUM(order_purchase_timestamp IS NULL) AS missing_purchase_time
FROM orders;

-- 4. 多商品订单
SELECT
    COUNT(*) AS multi_item_order_count,
    SUM(item_count) AS item_rows_in_multi_item_orders,
    MAX(item_count) AS max_items_per_order
FROM (
    SELECT order_id, COUNT(*) AS item_count
    FROM order_items
    GROUP BY order_id
    HAVING COUNT(*) > 1
) AS item_counts;

-- 5. 多支付订单
SELECT
    COUNT(*) AS multi_payment_order_count,
    MAX(payment_count) AS max_payments_per_order
FROM (
    SELECT order_id, COUNT(*) AS payment_count
    FROM order_payments
    GROUP BY order_id
    HAVING COUNT(*) > 1
) AS payment_counts;

-- 6. 外键完整性：结果应为 0
SELECT COUNT(*) AS orphan_orders
FROM orders o LEFT JOIN customers c ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

SELECT COUNT(*) AS orphan_order_items
FROM order_items oi LEFT JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;

-- 7. 已完成订单的配送日期完整性
SELECT
    COUNT(*) AS delivered_orders,
    SUM(order_delivered_customer_date IS NULL) AS delivered_missing_delivery_time
FROM orders
WHERE order_status = 'delivered';

USE olist_rebuild;

-- 商品明细先聚合到订单粒度，再计算订单级 GMV。
WITH order_item_summary AS (
    SELECT
        order_id,
        SUM(price) AS item_gmv,
        SUM(freight_value) AS freight_value,
        COUNT(*) AS item_count
    FROM order_items
    GROUP BY order_id
)
SELECT
    COUNT(*) AS delivered_order_count,
    ROUND(SUM(ois.item_gmv), 2) AS product_gmv,
    ROUND(SUM(ois.freight_value), 2) AS freight_total,
    ROUND(SUM(ois.item_gmv + ois.freight_value), 2) AS product_plus_freight,
    ROUND(SUM(ois.item_gmv) / COUNT(*), 2) AS avg_order_value
FROM orders o
INNER JOIN order_item_summary ois ON o.order_id = ois.order_id
WHERE o.order_status = 'delivered';

-- 支付先聚合到订单粒度，避免与商品明细形成多对多连接。
WITH payment_summary AS (
    SELECT
        order_id,
        SUM(payment_value) AS payment_total,
        COUNT(*) AS payment_record_count,
        COUNT(DISTINCT payment_type) AS payment_type_count
    FROM order_payments
    GROUP BY order_id
)
SELECT
    COUNT(*) AS paid_order_count,
    SUM(payment_record_count > 1) AS multi_payment_order_count,
    SUM(payment_type_count > 1) AS mixed_payment_order_count,
    ROUND(SUM(payment_total), 2) AS payment_total
FROM payment_summary;

USE olist_rebuild;

-- 目标粒度：一行一笔已完成订单。
-- 用于诊断商品金额 + 运费与支付总额之间的差异，不用于直接生成业务结论。
WITH order_item_summary AS (
    SELECT
        order_id,
        SUM(price) AS product_gmv,
        SUM(freight_value) AS freight_total,
        SUM(price + freight_value) AS order_total_with_freight
    FROM order_items
    GROUP BY order_id
),
payment_summary AS (
    SELECT
        order_id,
        COUNT(*) AS payment_record_count,
        COUNT(DISTINCT payment_type) AS payment_type_count,
        MAX(payment_type = 'voucher') AS has_voucher,
        GROUP_CONCAT(DISTINCT payment_type ORDER BY payment_type SEPARATOR '+') AS payment_types,
        SUM(payment_value) AS payment_total
    FROM order_payments
    GROUP BY order_id
),
reconciliation AS (
    SELECT
        o.order_id,
        o.order_purchase_timestamp,
        ROUND(ois.product_gmv, 2) AS product_gmv,
        ROUND(ois.freight_total, 2) AS freight_total,
        ROUND(ois.order_total_with_freight, 2) AS order_total_with_freight,
        ps.payment_record_count,
        ps.payment_type_count,
        COALESCE(ps.has_voucher, 0) AS has_voucher,
        ps.payment_types,
        ROUND(ps.payment_total, 2) AS payment_total,
        ROUND(COALESCE(ps.payment_total, 0) - ois.order_total_with_freight, 2) AS difference_amount
    FROM orders o
    INNER JOIN order_item_summary ois ON o.order_id = ois.order_id
    LEFT JOIN payment_summary ps ON o.order_id = ps.order_id
    WHERE o.order_status = 'delivered'
)
SELECT
    COUNT(*) AS delivered_order_count,
    SUM(payment_total IS NOT NULL) AS orders_with_payment,
    SUM(payment_total IS NULL) AS orders_without_payment,
    SUM(difference_amount <> 0) AS nonzero_difference_orders,
    SUM(ABS(difference_amount) > 0.01) AS difference_over_001_orders,
    SUM(ABS(difference_amount) > 1) AS difference_over_1_orders,
    ROUND(SUM(difference_amount), 2) AS total_difference,
    MAX(difference_amount) AS max_positive_difference,
    MIN(difference_amount) AS max_negative_difference
FROM reconciliation;

-- 查看差异最大的订单。先执行汇总，再执行本查询。
WITH order_item_summary AS (
    SELECT
        order_id,
        SUM(price) AS product_gmv,
        SUM(freight_value) AS freight_total,
        SUM(price + freight_value) AS order_total_with_freight
    FROM order_items
    GROUP BY order_id
),
payment_summary AS (
    SELECT
        order_id,
        COUNT(*) AS payment_record_count,
        COUNT(DISTINCT payment_type) AS payment_type_count,
        MAX(payment_type = 'voucher') AS has_voucher,
        GROUP_CONCAT(DISTINCT payment_type ORDER BY payment_type SEPARATOR '+') AS payment_types,
        SUM(payment_value) AS payment_total
    FROM order_payments
    GROUP BY order_id
),
reconciliation AS (
    SELECT
        o.order_id,
        ROUND(ois.product_gmv, 2) AS product_gmv,
        ROUND(ois.freight_total, 2) AS freight_total,
        ROUND(ois.order_total_with_freight, 2) AS order_total_with_freight,
        ps.payment_record_count,
        ps.payment_type_count,
        COALESCE(ps.has_voucher, 0) AS has_voucher,
        ps.payment_types,
        ROUND(ps.payment_total, 2) AS payment_total,
        ROUND(COALESCE(ps.payment_total, 0) - ois.order_total_with_freight, 2) AS difference_amount
    FROM orders o
    INNER JOIN order_item_summary ois ON o.order_id = ois.order_id
    LEFT JOIN payment_summary ps ON o.order_id = ps.order_id
    WHERE o.order_status = 'delivered'
)
SELECT *
FROM reconciliation
WHERE difference_amount <> 0
ORDER BY ABS(difference_amount) DESC
LIMIT 50;

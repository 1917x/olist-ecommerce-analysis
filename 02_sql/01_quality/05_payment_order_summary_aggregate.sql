USE olist_rebuild;

-- 目标：先输出少量汇总行，观察代金券与其他支付方式的组合结构。
-- 明细结果见 04_payment_order_summary.sql。
WITH order_item_summary AS (
    SELECT
        order_id,
        SUM(price) AS product_gmv,
        SUM(freight_value) AS freight_total,
        SUM(price + freight_value) AS order_total_with_freight
    FROM order_items
    GROUP BY order_id
),
payment_order_summary AS (
    SELECT
        order_id,
        COUNT(*) AS payment_record_count,
        COUNT(DISTINCT payment_type) AS payment_type_count,
        MAX(payment_type = 'voucher') AS has_voucher,
        COUNT(DISTINCT CASE
            WHEN payment_type NOT IN ('voucher', 'not_defined') THEN payment_type
        END) AS settlement_type_count,
        GROUP_CONCAT(DISTINCT CASE
            WHEN payment_type NOT IN ('voucher', 'not_defined') THEN payment_type
        END ORDER BY payment_type SEPARATOR '+') AS settlement_types,
        SUM(payment_value) AS payment_total
    FROM order_payments
    GROUP BY order_id
),
order_payment_features AS (
    SELECT
        o.order_id,
        ois.product_gmv,
        ois.order_total_with_freight,
        pos.payment_record_count,
        pos.payment_type_count,
        pos.has_voucher,
        CASE
            WHEN pos.settlement_type_count = 0 THEN 'voucher_only'
            WHEN pos.settlement_type_count = 1 THEN pos.settlement_types
            ELSE 'mixed_non_voucher'
        END AS settlement_type,
        pos.payment_total
    FROM orders o
    INNER JOIN order_item_summary ois ON o.order_id = ois.order_id
    INNER JOIN payment_order_summary pos ON o.order_id = pos.order_id
    WHERE o.order_status = 'delivered'
)
SELECT
    has_voucher,
    settlement_type,
    COUNT(*) AS order_count,
    SUM(payment_record_count > 1) AS multi_payment_order_count,
    SUM(payment_type_count > 1) AS mixed_payment_order_count,
    ROUND(AVG(product_gmv), 2) AS avg_product_gmv,
    ROUND(AVG(order_total_with_freight), 2) AS avg_order_total_with_freight,
    ROUND(AVG(payment_total), 2) AS avg_payment_total
FROM order_payment_features
GROUP BY has_voucher, settlement_type
ORDER BY order_count DESC;

USE olist_rebuild;

-- 目标粒度：一行一笔已完成订单。
-- 先分别聚合商品明细和支付记录，再连接订单表，避免多对多连接导致 GMV 重复计算。
WITH order_item_summary AS (
    SELECT
        order_id,
        SUM(price) AS product_gmv,
        SUM(freight_value) AS freight_total,
        SUM(price + freight_value) AS order_total_with_freight,
        COUNT(*) AS item_count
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
)
SELECT
    o.order_id,
    o.order_purchase_timestamp,
    ois.item_count,
    ROUND(ois.product_gmv, 2) AS product_gmv,
    ROUND(ois.freight_total, 2) AS freight_total,
    ROUND(ois.order_total_with_freight, 2) AS order_total_with_freight,
    pos.payment_record_count,
    pos.payment_type_count,
    pos.has_voucher,
    CASE
        WHEN pos.settlement_type_count = 0 THEN 'voucher_only'
        WHEN pos.settlement_type_count = 1 THEN pos.settlement_types
        ELSE 'mixed_non_voucher'
    END AS settlement_type,
    ROUND(pos.payment_total, 2) AS payment_total,
    ROUND(pos.payment_total - ois.order_total_with_freight, 2) AS payment_minus_order_total
FROM orders o
INNER JOIN order_item_summary ois ON o.order_id = ois.order_id
INNER JOIN payment_order_summary pos ON o.order_id = pos.order_id
WHERE o.order_status = 'delivered'
ORDER BY o.order_id;

-- 阅读结果时重点关注：
-- 1. has_voucher = 1 且 settlement_type 非 voucher_only 的订单。
-- 2. payment_record_count > 1 但 payment_type_count = 1 的订单。
-- 3. payment_minus_order_total 不为 0 的订单，后续解释付款额与商品/运费总额差异。

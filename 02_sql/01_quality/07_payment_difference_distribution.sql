USE olist_rebuild;

-- Target grain: one delivered order with a payment record.
-- Purpose: describe reconciliation differences; not for GMV calculation or causal conclusions.
WITH order_item_summary AS (
    SELECT
        order_id,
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
        ps.payment_record_count,
        ps.payment_type_count,
        ps.has_voucher,
        ps.payment_types,
        ROUND(ps.payment_total - ois.order_total_with_freight, 2) AS difference_amount
    FROM orders o
    INNER JOIN order_item_summary ois ON o.order_id = ois.order_id
    INNER JOIN payment_summary ps ON o.order_id = ps.order_id
    WHERE o.order_status = 'delivered'
)
SELECT
    CASE
        WHEN ABS(difference_amount) <= 0.01 THEN '0.00-0.01'
        WHEN ABS(difference_amount) <= 1 THEN '0.01-1.00'
        WHEN ABS(difference_amount) <= 10 THEN '1.00-10.00'
        WHEN ABS(difference_amount) <= 50 THEN '10.00-50.00'
        ELSE 'over_50.00'
    END AS absolute_difference_bucket,
    COUNT(*) AS order_count,
    ROUND(COUNT(*) / SUM(COUNT(*)) OVER () * 100, 2) AS order_share_pct,
    SUM(difference_amount > 0.01) AS positive_difference_orders,
    SUM(difference_amount < -0.01) AS negative_difference_orders,
    ROUND(SUM(difference_amount), 2) AS signed_difference_total,
    ROUND(AVG(ABS(difference_amount)), 2) AS average_absolute_difference,
    MAX(ABS(difference_amount)) AS max_absolute_difference
FROM reconciliation
GROUP BY absolute_difference_bucket
ORDER BY
    CASE absolute_difference_bucket
        WHEN '0.00-0.01' THEN 1
        WHEN '0.01-1.00' THEN 2
        WHEN '1.00-10.00' THEN 3
        WHEN '10.00-50.00' THEN 4
        ELSE 5
    END;

-- Focus on orders whose absolute difference exceeds 1.00.
WITH order_item_summary AS (
    SELECT order_id, SUM(price + freight_value) AS order_total_with_freight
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
        ps.payment_record_count,
        ps.payment_type_count,
        ps.has_voucher,
        ps.payment_types,
        ROUND(ps.payment_total - ois.order_total_with_freight, 2) AS difference_amount
    FROM orders o
    INNER JOIN order_item_summary ois ON o.order_id = ois.order_id
    INNER JOIN payment_summary ps ON o.order_id = ps.order_id
    WHERE o.order_status = 'delivered'
)
SELECT
    payment_types,
    has_voucher,
    payment_record_count,
    payment_type_count,
    COUNT(*) AS difference_over_1_order_count,
    SUM(difference_amount > 1) AS positive_difference_order_count,
    SUM(difference_amount < -1) AS negative_difference_order_count,
    ROUND(SUM(difference_amount), 2) AS signed_difference_total,
    ROUND(AVG(ABS(difference_amount)), 2) AS average_absolute_difference,
    MAX(ABS(difference_amount)) AS max_absolute_difference
FROM reconciliation
WHERE ABS(difference_amount) > 1
GROUP BY payment_types, has_voucher, payment_record_count, payment_type_count
ORDER BY difference_over_1_order_count DESC, max_absolute_difference DESC;

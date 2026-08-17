USE olist_rebuild;

-- Robustness check: compare delivery lateness and review outcomes by customer
-- state. All states are shown; the second result set uses a minimum reviewed
-- order count so small samples do not dominate interpretation.

WITH order_review_summary AS (
    SELECT
        order_id,
        AVG(review_score) AS average_review_score
    FROM order_reviews
    GROUP BY order_id
),
reviewed_delivery_base AS (
    SELECT
        c.customer_state,
        o.order_id,
        DATEDIFF(DATE(o.order_delivered_customer_date), DATE(o.order_purchase_timestamp)) AS delivery_days,
        CASE
            WHEN DATEDIFF(DATE(o.order_delivered_customer_date), DATE(o.order_estimated_delivery_date)) > 0 THEN 1
            ELSE 0
        END AS is_late,
        ors.average_review_score
    FROM orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    INNER JOIN order_review_summary ors ON o.order_id = ors.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL
)
-- 1. All states, including sample size.
SELECT
    customer_state,
    COUNT(*) AS reviewed_order_count,
    SUM(is_late) AS late_order_count,
    ROUND(AVG(is_late) * 100, 2) AS late_order_rate_pct,
    ROUND(AVG(delivery_days), 2) AS average_delivery_days,
    ROUND(AVG(average_review_score), 2) AS average_review_score,
    ROUND(AVG(average_review_score <= 2) * 100, 2) AS low_score_order_rate_pct,
    CASE WHEN COUNT(*) >= 500 THEN 'stable_for_comparison' ELSE 'small_sample' END AS sample_size_flag
FROM reviewed_delivery_base
GROUP BY customer_state
ORDER BY reviewed_order_count DESC, customer_state;

-- 2. States with at least 500 reviewed orders: within-state comparison.
WITH order_review_summary AS (
    SELECT
        order_id,
        AVG(review_score) AS average_review_score
    FROM order_reviews
    GROUP BY order_id
),
reviewed_delivery_base AS (
    SELECT
        c.customer_state,
        o.order_id,
        DATEDIFF(DATE(o.order_delivered_customer_date), DATE(o.order_purchase_timestamp)) AS delivery_days,
        CASE
            WHEN DATEDIFF(DATE(o.order_delivered_customer_date), DATE(o.order_estimated_delivery_date)) > 0 THEN 1
            ELSE 0
        END AS is_late,
        ors.average_review_score
    FROM orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    INNER JOIN order_review_summary ors ON o.order_id = ors.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL
),
state_summary AS (
    SELECT
        customer_state,
        COUNT(*) AS reviewed_order_count,
        SUM(is_late) AS late_order_count,
        AVG(CASE WHEN is_late = 1 THEN average_review_score END) AS late_average_review_score,
        AVG(CASE WHEN is_late = 0 THEN average_review_score END) AS on_time_average_review_score,
        AVG(CASE WHEN is_late = 1 THEN average_review_score <= 2 END) * 100 AS late_low_score_rate_pct,
        AVG(CASE WHEN is_late = 0 THEN average_review_score <= 2 END) * 100 AS on_time_low_score_rate_pct
    FROM reviewed_delivery_base
    GROUP BY customer_state
)
SELECT
    customer_state,
    reviewed_order_count,
    late_order_count,
    ROUND(late_order_count / reviewed_order_count * 100, 2) AS late_order_rate_pct,
    ROUND(late_average_review_score, 2) AS late_average_review_score,
    ROUND(on_time_average_review_score, 2) AS on_time_average_review_score,
    ROUND(on_time_average_review_score - late_average_review_score, 2) AS review_score_gap,
    ROUND(late_low_score_rate_pct, 2) AS late_low_score_rate_pct,
    ROUND(on_time_low_score_rate_pct, 2) AS on_time_low_score_rate_pct
FROM state_summary
WHERE reviewed_order_count >= 500
ORDER BY review_score_gap DESC, reviewed_order_count DESC;

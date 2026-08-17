USE olist_rebuild;

-- Business question: Is delivery timeliness associated with review scores?
-- Date-grain rule: compare delivery and estimated dates, not timestamps.
-- Target grain for relationship analysis: one delivered order with one
-- aggregated review record.

WITH order_review_summary AS (
    SELECT
        order_id,
        COUNT(*) AS review_count,
        AVG(review_score) AS average_review_score
    FROM order_reviews
    GROUP BY order_id
),
delivered_order_base AS (
    SELECT
        o.order_id,
        o.order_purchase_timestamp,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date,
        DATEDIFF(
            DATE(o.order_delivered_customer_date),
            DATE(o.order_purchase_timestamp)
        ) AS delivery_days,
        DATEDIFF(
            DATE(o.order_delivered_customer_date),
            DATE(o.order_estimated_delivery_date)
        ) AS delivery_vs_estimated_days
    FROM orders o
    WHERE o.order_status = 'delivered'
),
order_level_analysis_base AS (
    SELECT
        dob.*,
        ors.review_count,
        ors.average_review_score,
        CASE
            WHEN dob.order_delivered_customer_date IS NULL
              OR dob.order_estimated_delivery_date IS NULL THEN NULL
            WHEN dob.delivery_vs_estimated_days > 0 THEN 1
            ELSE 0
        END AS is_late,
        CASE
            WHEN ors.average_review_score IS NULL THEN NULL
            WHEN ors.average_review_score <= 2 THEN 1
            ELSE 0
        END AS is_low_score
    FROM delivered_order_base dob
    LEFT JOIN order_review_summary ors ON dob.order_id = ors.order_id
)
-- 1. Coverage and fulfillment baseline.
SELECT
    COUNT(*) AS delivered_order_count,
    SUM(order_delivered_customer_date IS NOT NULL) AS complete_delivery_date_order_count,
    SUM(average_review_score IS NOT NULL) AS reviewed_order_count,
    SUM(order_delivered_customer_date IS NOT NULL AND average_review_score IS NOT NULL) AS relationship_analysis_order_count,
    ROUND(AVG(CASE WHEN order_delivered_customer_date IS NOT NULL THEN delivery_days END), 2) AS average_delivery_days,
    SUM(is_late = 1) AS late_order_count,
    ROUND(AVG(CASE WHEN is_late IS NOT NULL THEN is_late END) * 100, 2) AS late_order_rate_pct
FROM order_level_analysis_base;

-- 2. Compare reviewed on-time and late orders.
WITH order_review_summary AS (
    SELECT
        order_id,
        COUNT(*) AS review_count,
        AVG(review_score) AS average_review_score
    FROM order_reviews
    GROUP BY order_id
),
relationship_base AS (
    SELECT
        o.order_id,
        DATEDIFF(DATE(o.order_delivered_customer_date), DATE(o.order_purchase_timestamp)) AS delivery_days,
        CASE
            WHEN DATEDIFF(DATE(o.order_delivered_customer_date), DATE(o.order_estimated_delivery_date)) > 0 THEN 'late'
            ELSE 'on_time_or_early'
        END AS delivery_status_group,
        ors.review_count,
        ors.average_review_score
    FROM orders o
    INNER JOIN order_review_summary ors ON o.order_id = ors.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL
)
SELECT
    delivery_status_group,
    COUNT(*) AS reviewed_order_count,
    ROUND(AVG(delivery_days), 2) AS average_delivery_days,
    ROUND(AVG(average_review_score), 2) AS average_review_score,
    SUM(average_review_score <= 2) AS low_score_order_count,
    ROUND(AVG(average_review_score <= 2) * 100, 2) AS low_score_order_rate_pct
FROM relationship_base
GROUP BY delivery_status_group
ORDER BY delivery_status_group;

-- 3. Review score by delivery-time quartile among reviewed orders.
WITH order_review_summary AS (
    SELECT order_id, AVG(review_score) AS average_review_score
    FROM order_reviews
    GROUP BY order_id
),
reviewed_delivery_base AS (
    SELECT
        o.order_id,
        DATEDIFF(DATE(o.order_delivered_customer_date), DATE(o.order_purchase_timestamp)) AS delivery_days,
        ors.average_review_score
    FROM orders o
    INNER JOIN order_review_summary ors ON o.order_id = ors.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL
),
quartiled_delivery AS (
    SELECT
        *,
        NTILE(4) OVER (ORDER BY delivery_days, order_id) AS delivery_time_quartile
    FROM reviewed_delivery_base
)
SELECT
    delivery_time_quartile,
    COUNT(*) AS reviewed_order_count,
    MIN(delivery_days) AS minimum_delivery_days,
    MAX(delivery_days) AS maximum_delivery_days,
    ROUND(AVG(delivery_days), 2) AS average_delivery_days,
    ROUND(AVG(average_review_score), 2) AS average_review_score,
    SUM(average_review_score <= 2) AS low_score_order_count,
    ROUND(AVG(average_review_score <= 2) * 100, 2) AS low_score_order_rate_pct
FROM quartiled_delivery
GROUP BY delivery_time_quartile
ORDER BY delivery_time_quartile;

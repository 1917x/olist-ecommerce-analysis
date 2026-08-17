USE olist_rebuild;

-- Power BI export: one row per delivered order.
-- This table owns order-level KPIs. Do not calculate order count or order GMV
-- from the item-level export.
WITH order_review_summary AS (
    SELECT
        order_id,
        COUNT(*) AS review_count,
        AVG(review_score) AS average_review_score
    FROM order_reviews
    GROUP BY order_id
),
delivered_order_fact AS (
    SELECT
        o.order_id,
        DATE(o.order_purchase_timestamp) AS purchase_date,
        c.customer_state,
        ROUND(SUM(oi.price), 2) AS order_gmv,
        ROUND(SUM(oi.freight_value), 2) AS order_freight,
        COUNT(*) AS order_item_count,
        COUNT(DISTINCT oi.product_id) AS distinct_product_count,
        CASE
            WHEN o.order_delivered_customer_date IS NULL THEN NULL
            ELSE DATEDIFF(DATE(o.order_delivered_customer_date), DATE(o.order_purchase_timestamp))
        END AS delivery_days,
        CASE
            WHEN o.order_delivered_customer_date IS NULL
              OR o.order_estimated_delivery_date IS NULL THEN NULL
            WHEN DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date) THEN 1
            ELSE 0
        END AS is_late,
        CASE
            WHEN o.order_delivered_customer_date IS NULL
              OR o.order_estimated_delivery_date IS NULL THEN 'missing_delivery_dates'
            WHEN DATE(o.order_delivered_customer_date) > DATE(o.order_estimated_delivery_date) THEN 'late'
            ELSE 'on_time_or_early'
        END AS delivery_status_group,
        ors.review_count,
        ROUND(ors.average_review_score, 2) AS average_review_score,
        CASE
            WHEN ors.average_review_score IS NULL THEN NULL
            WHEN ors.average_review_score <= 2 THEN 1
            ELSE 0
        END AS is_low_score,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date
    FROM orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    LEFT JOIN order_review_summary ors ON o.order_id = ors.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY
        o.order_id,
        DATE(o.order_purchase_timestamp),
        c.customer_state,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date,
        ors.review_count,
        ors.average_review_score
),
delivery_quartiles AS (
    SELECT
        order_id,
        NTILE(4) OVER (ORDER BY delivery_days, order_id) AS delivery_time_quartile
    FROM delivered_order_fact
    WHERE order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
      AND average_review_score IS NOT NULL
)
SELECT
    dof.order_id,
    dof.purchase_date,
    dof.customer_state,
    dof.order_gmv,
    dof.order_freight,
    dof.order_item_count,
    dof.distinct_product_count,
    dof.delivery_days,
    dof.is_late,
    dof.delivery_status_group,
    dof.review_count,
    dof.average_review_score,
    dof.is_low_score,
    dq.delivery_time_quartile
FROM delivered_order_fact dof
LEFT JOIN delivery_quartiles dq ON dof.order_id = dq.order_id
ORDER BY purchase_date, dof.order_id;

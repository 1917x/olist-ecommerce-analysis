USE olist_rebuild;

-- Business question: Which customer states contribute the most GMV, and is the
-- contribution driven by order volume or average order value?
-- Target grain: one row per customer_state, restricted to delivered orders.
-- Input tables: orders, customers, order_items.

WITH delivered_order_base AS (
    SELECT
        o.order_id,
        c.customer_unique_id,
        c.customer_state,
        SUM(oi.price) AS order_gmv,
        SUM(oi.freight_value) AS order_freight,
        COUNT(*) AS order_item_count
    FROM orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id, c.customer_unique_id, c.customer_state
),
region_summary AS (
    SELECT
        customer_state,
        COUNT(*) AS order_count,
        COUNT(DISTINCT customer_unique_id) AS real_customer_count,
        SUM(order_gmv) AS gmv,
        SUM(order_freight) AS freight_total,
        AVG(order_gmv) AS average_order_gmv,
        AVG(order_freight) AS average_order_freight,
        AVG(order_item_count) AS average_items_per_order
    FROM delivered_order_base
    GROUP BY customer_state
)
SELECT
    ROW_NUMBER() OVER (ORDER BY gmv DESC) AS gmv_rank,
    customer_state,
    order_count,
    ROUND(order_count / SUM(order_count) OVER () * 100, 2) AS order_share_pct,
    real_customer_count,
    ROUND(gmv, 2) AS gmv,
    ROUND(gmv / SUM(gmv) OVER () * 100, 2) AS gmv_share_pct,
    ROUND(average_order_gmv, 2) AS average_order_gmv,
    ROUND(freight_total, 2) AS freight_total,
    ROUND(average_order_freight, 2) AS average_order_freight,
    ROUND(average_items_per_order, 2) AS average_items_per_order
FROM region_summary
ORDER BY gmv DESC, customer_state;

-- Validation: state-level results must roll up to the order-level baseline.
WITH delivered_order_base AS (
    SELECT
        o.order_id,
        c.customer_unique_id,
        c.customer_state,
        SUM(oi.price) AS order_gmv,
        SUM(oi.freight_value) AS order_freight
    FROM orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id, c.customer_unique_id, c.customer_state
),
region_summary AS (
    SELECT
        customer_state,
        COUNT(*) AS order_count,
        COUNT(DISTINCT customer_unique_id) AS real_customer_count,
        SUM(order_gmv) AS gmv,
        SUM(order_freight) AS freight_total
    FROM delivered_order_base
    GROUP BY customer_state
)
SELECT
    COUNT(*) AS state_count,
    SUM(order_count) AS delivered_order_count,
    SUM(real_customer_count) AS state_level_customer_count,
    ROUND(SUM(gmv), 2) AS delivered_product_gmv,
    ROUND(SUM(freight_total), 2) AS delivered_freight_total
FROM region_summary;

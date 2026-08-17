USE olist_rebuild;

-- Target grain: one delivered order.
-- Input tables: orders, customers, order_items.
-- GMV is product price only; freight is reported separately.
WITH delivered_order_base AS (
    SELECT
        o.order_id,
        c.customer_unique_id,
        c.customer_state,
        o.order_purchase_timestamp,
        SUM(oi.price) AS order_gmv,
        SUM(oi.freight_value) AS order_freight,
        COUNT(*) AS order_item_count,
        COUNT(DISTINCT oi.product_id) AS distinct_product_count
    FROM orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY
        o.order_id,
        c.customer_unique_id,
        c.customer_state,
        o.order_purchase_timestamp
)
SELECT
    order_id,
    customer_unique_id,
    customer_state,
    order_purchase_timestamp,
    ROUND(order_gmv, 2) AS order_gmv,
    ROUND(order_freight, 2) AS order_freight,
    order_item_count,
    distinct_product_count
FROM delivered_order_base
ORDER BY order_purchase_timestamp, order_id;

-- Validation: this result must match the established delivered-order baseline.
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
)
SELECT
    COUNT(*) AS delivered_order_count,
    COUNT(DISTINCT customer_unique_id) AS real_customer_count,
    COUNT(DISTINCT customer_state) AS state_count,
    ROUND(SUM(order_gmv), 2) AS delivered_product_gmv,
    ROUND(SUM(order_freight), 2) AS delivered_freight_total,
    ROUND(AVG(order_gmv), 2) AS average_order_gmv
FROM delivered_order_base;

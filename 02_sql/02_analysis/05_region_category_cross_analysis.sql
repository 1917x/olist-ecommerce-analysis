USE olist_rebuild;

-- Business question: Do category mixes help explain state-level differences in
-- order value and freight? Focus on states with at least 1,000 delivered orders.
-- Target grain: one row per selected customer_state and category_name.
-- A positive category_share_gap_pct_point means the category's GMV share in a
-- state is above its GMV share across all delivered orders.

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
state_summary AS (
    SELECT
        customer_state,
        COUNT(*) AS state_order_count,
        SUM(order_gmv) AS state_gmv,
        SUM(order_freight) AS state_freight_total,
        AVG(order_gmv) AS state_average_order_gmv
    FROM delivered_order_base
    GROUP BY customer_state
),
delivered_item_category_base AS (
    SELECT
        c.customer_state,
        oi.order_id,
        oi.price,
        oi.freight_value,
        CASE
            WHEN p.product_category_name IS NULL
                 OR p.product_category_name = ''
                 OR ct.product_category_name_english IS NULL
                 OR ct.product_category_name_english = ''
                THEN 'Unknown'
            ELSE ct.product_category_name_english
        END AS category_name
    FROM orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    INNER JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN category_translation ct
        ON p.product_category_name = ct.product_category_name
    WHERE o.order_status = 'delivered'
),
state_category_summary AS (
    SELECT
        customer_state,
        category_name,
        COUNT(*) AS item_count,
        COUNT(DISTINCT order_id) AS category_order_count,
        SUM(price) AS category_gmv,
        SUM(freight_value) AS category_freight_total,
        AVG(price) AS average_item_price,
        AVG(freight_value) AS average_item_freight
    FROM delivered_item_category_base
    GROUP BY customer_state, category_name
),
global_category_summary AS (
    SELECT
        category_name,
        SUM(category_gmv) AS global_category_gmv
    FROM state_category_summary
    GROUP BY category_name
),
global_category_metrics AS (
    SELECT
        category_name,
        global_category_gmv / SUM(global_category_gmv) OVER () * 100 AS national_category_gmv_share_pct
    FROM global_category_summary
),
state_category_metrics AS (
    SELECT
        scs.customer_state,
        scs.category_name,
        ss.state_order_count,
        ss.state_gmv,
        ss.state_average_order_gmv,
        scs.item_count,
        scs.category_order_count,
        scs.category_gmv,
        scs.category_freight_total,
        scs.average_item_price,
        scs.average_item_freight,
        scs.category_gmv / ss.state_gmv * 100 AS state_category_gmv_share_pct,
        gcm.national_category_gmv_share_pct
    FROM state_category_summary scs
    INNER JOIN state_summary ss ON scs.customer_state = ss.customer_state
    INNER JOIN global_category_metrics gcm ON scs.category_name = gcm.category_name
    WHERE ss.state_order_count >= 1000
),
ranked_state_categories AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY customer_state
            ORDER BY category_gmv DESC, category_name
        ) AS state_category_gmv_rank
    FROM state_category_metrics
)
SELECT
    customer_state,
    state_order_count,
    ROUND(state_gmv, 2) AS state_gmv,
    ROUND(state_average_order_gmv, 2) AS state_average_order_gmv,
    state_category_gmv_rank,
    category_name,
    category_order_count,
    item_count,
    ROUND(category_gmv, 2) AS category_gmv,
    ROUND(state_category_gmv_share_pct, 2) AS state_category_gmv_share_pct,
    ROUND(national_category_gmv_share_pct, 2) AS national_category_gmv_share_pct,
    ROUND(
        state_category_gmv_share_pct - national_category_gmv_share_pct,
        2
    ) AS category_share_gap_pct_point,
    ROUND(average_item_price, 2) AS average_item_price,
    ROUND(average_item_freight, 2) AS average_item_freight
FROM ranked_state_categories
WHERE state_category_gmv_rank <= 3
ORDER BY state_gmv DESC, state_category_gmv_rank;

-- Validation: confirm the selected-state scope used by the cross analysis.
WITH delivered_order_base AS (
    SELECT
        o.order_id,
        c.customer_state,
        SUM(oi.price) AS order_gmv,
        SUM(oi.freight_value) AS order_freight
    FROM orders o
    INNER JOIN customers c ON o.customer_id = c.customer_id
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id, c.customer_state
),
state_summary AS (
    SELECT
        customer_state,
        COUNT(*) AS state_order_count,
        SUM(order_gmv) AS state_gmv,
        SUM(order_freight) AS state_freight_total
    FROM delivered_order_base
    GROUP BY customer_state
)
SELECT
    COUNT(*) AS selected_state_count,
    SUM(state_order_count) AS selected_delivered_order_count,
    ROUND(SUM(state_gmv), 2) AS selected_product_gmv,
    ROUND(SUM(state_freight_total), 2) AS selected_freight_total
FROM state_summary
WHERE state_order_count >= 1000;

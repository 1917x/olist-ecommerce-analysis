USE olist_rebuild;

-- Purpose: validate the Unknown category and compare stable categories by
-- freight burden and by the gap between GMV share and item share.
-- A positive value_share_gap_pct_point indicates GMV contribution exceeds
-- item-volume contribution; a negative value indicates the reverse.

WITH delivered_item_category_base AS (
    SELECT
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
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    INNER JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN category_translation ct
        ON p.product_category_name = ct.product_category_name
    WHERE o.order_status = 'delivered'
),
category_summary AS (
    SELECT
        category_name,
        COUNT(*) AS item_count,
        COUNT(DISTINCT order_id) AS category_order_count,
        SUM(price) AS gmv,
        SUM(freight_value) AS freight_total
    FROM delivered_item_category_base
    GROUP BY category_name
),
category_metrics AS (
    SELECT
        category_name,
        item_count,
        category_order_count,
        gmv,
        freight_total,
        item_count / SUM(item_count) OVER () * 100 AS item_share_pct,
        gmv / SUM(gmv) OVER () * 100 AS gmv_share_pct,
        gmv / NULLIF(item_count, 0) AS average_item_price,
        freight_total / NULLIF(item_count, 0) AS average_item_freight
    FROM category_summary
)
SELECT
    category_name,
    item_count,
    category_order_count,
    ROUND(item_share_pct, 2) AS item_share_pct,
    ROUND(gmv, 2) AS gmv,
    ROUND(gmv_share_pct, 2) AS gmv_share_pct,
    ROUND(average_item_price, 2) AS average_item_price,
    ROUND(freight_total, 2) AS freight_total,
    ROUND(average_item_freight, 2) AS average_item_freight
FROM category_metrics
WHERE category_name = 'Unknown';

-- Compare freight only among categories with at least 500 category orders.
WITH delivered_item_category_base AS (
    SELECT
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
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    INNER JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN category_translation ct
        ON p.product_category_name = ct.product_category_name
    WHERE o.order_status = 'delivered'
),
category_summary AS (
    SELECT
        category_name,
        COUNT(*) AS item_count,
        COUNT(DISTINCT order_id) AS category_order_count,
        SUM(price) AS gmv,
        SUM(freight_value) AS freight_total
    FROM delivered_item_category_base
    GROUP BY category_name
)
SELECT
    category_name,
    category_order_count,
    item_count,
    ROUND(gmv, 2) AS gmv,
    ROUND(freight_total / item_count, 2) AS average_item_freight,
    ROUND(freight_total / gmv * 100, 2) AS freight_to_gmv_pct
FROM category_summary
WHERE category_order_count >= 500
ORDER BY average_item_freight DESC, category_order_count DESC;

-- Compare price-driven versus volume-driven contribution without arbitrary labels.
WITH delivered_item_category_base AS (
    SELECT
        oi.order_id,
        oi.price,
        CASE
            WHEN p.product_category_name IS NULL
                 OR p.product_category_name = ''
                 OR ct.product_category_name_english IS NULL
                 OR ct.product_category_name_english = ''
                THEN 'Unknown'
            ELSE ct.product_category_name_english
        END AS category_name
    FROM orders o
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    INNER JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN category_translation ct
        ON p.product_category_name = ct.product_category_name
    WHERE o.order_status = 'delivered'
),
category_summary AS (
    SELECT
        category_name,
        COUNT(*) AS item_count,
        COUNT(DISTINCT order_id) AS category_order_count,
        SUM(price) AS gmv
    FROM delivered_item_category_base
    GROUP BY category_name
),
category_metrics AS (
    SELECT
        category_name,
        item_count,
        category_order_count,
        gmv,
        item_count / SUM(item_count) OVER () * 100 AS item_share_pct,
        gmv / SUM(gmv) OVER () * 100 AS gmv_share_pct,
        gmv / NULLIF(item_count, 0) AS average_item_price
    FROM category_summary
)
SELECT
    category_name,
    category_order_count,
    item_count,
    ROUND(item_share_pct, 2) AS item_share_pct,
    ROUND(gmv, 2) AS gmv,
    ROUND(gmv_share_pct, 2) AS gmv_share_pct,
    ROUND(gmv_share_pct - item_share_pct, 2) AS value_share_gap_pct_point,
    ROUND(average_item_price, 2) AS average_item_price
FROM category_metrics
WHERE category_order_count >= 500
ORDER BY value_share_gap_pct_point DESC, category_order_count DESC;

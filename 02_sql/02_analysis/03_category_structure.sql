USE olist_rebuild;

-- Business question: Which product categories contribute the most GMV,
-- and are they driven by item volume or item price?
-- Target grain: one row per delivered order item after category mapping.
-- Important: category_order_count is distinct orders within each category;
-- it is not additive across categories because one order may contain multiple categories.

WITH delivered_item_category_base AS (
    SELECT
        oi.order_id,
        oi.product_id,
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
        SUM(freight_value) AS freight_total,
        AVG(price) AS average_item_price,
        AVG(freight_value) AS average_item_freight
    FROM delivered_item_category_base
    GROUP BY category_name
)
SELECT
    ROW_NUMBER() OVER (ORDER BY gmv DESC) AS gmv_rank,
    category_name,
    item_count,
    category_order_count,
    ROUND(item_count / SUM(item_count) OVER () * 100, 2) AS item_share_pct,
    ROUND(gmv, 2) AS gmv,
    ROUND(gmv / SUM(gmv) OVER () * 100, 2) AS gmv_share_pct,
    ROUND(average_item_price, 2) AS average_item_price,
    ROUND(freight_total, 2) AS freight_total,
    ROUND(average_item_freight, 2) AS average_item_freight
FROM category_summary
ORDER BY gmv DESC, category_name;

-- Validation: category-level item totals must roll up to the delivered-item baseline.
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
        SUM(price) AS gmv,
        SUM(freight_value) AS freight_total
    FROM delivered_item_category_base
    GROUP BY category_name
)
SELECT
    COUNT(*) AS category_count,
    SUM(item_count) AS delivered_item_count,
    ROUND(SUM(gmv), 2) AS delivered_product_gmv,
    ROUND(SUM(freight_total), 2) AS delivered_freight_total
FROM category_summary;

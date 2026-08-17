USE olist_rebuild;

-- Power BI export: one row per delivered order item.
-- This table owns category and item-level metrics.
SELECT
    CONCAT(oi.order_id, '-', oi.order_item_id) AS order_item_key,
    oi.order_id,
    DATE(o.order_purchase_timestamp) AS purchase_date,
    c.customer_state,
    CASE
        WHEN p.product_category_name IS NULL
          OR p.product_category_name = ''
          OR ct.product_category_name_english IS NULL
          OR ct.product_category_name_english = '' THEN 'Unknown'
        ELSE ct.product_category_name_english
    END AS category_name,
    oi.product_id,
    oi.order_item_id,
    ROUND(oi.price, 2) AS item_price,
    ROUND(oi.freight_value, 2) AS item_freight
FROM orders o
INNER JOIN customers c ON o.customer_id = c.customer_id
INNER JOIN order_items oi ON o.order_id = oi.order_id
INNER JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation ct
    ON p.product_category_name = ct.product_category_name
WHERE o.order_status = 'delivered'
ORDER BY purchase_date, oi.order_id, oi.order_item_id;

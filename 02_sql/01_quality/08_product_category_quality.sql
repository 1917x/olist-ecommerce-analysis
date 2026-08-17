USE olist_rebuild;

-- Input tables: products, category_translation, order_items.
-- Check grains, category coverage, numeric validity, and product join completeness.

-- 1. Row-count baseline.
SELECT 'products' AS table_name, COUNT(*) AS row_count FROM products
UNION ALL
SELECT 'category_translation', COUNT(*) FROM category_translation;

-- 2. Product category and descriptive-field missingness.
SELECT
    SUM(product_category_name IS NULL OR product_category_name = '') AS missing_category_count,
    SUM(product_name_length IS NULL) AS missing_name_length_count,
    SUM(product_description_length IS NULL) AS missing_description_length_count,
    SUM(product_photos_qty IS NULL) AS missing_photo_count,
    SUM(product_weight_g IS NULL) AS missing_weight_count,
    SUM(product_length_cm IS NULL OR product_height_cm IS NULL OR product_width_cm IS NULL) AS missing_dimension_count
FROM products;

-- 3. Numeric validity. All counts should be zero.
SELECT
    COALESCE(SUM(product_name_length < 0), 0) AS negative_name_length_count,
    COALESCE(SUM(product_description_length < 0), 0) AS negative_description_length_count,
    COALESCE(SUM(product_photos_qty < 0), 0) AS negative_photo_count,
    COALESCE(SUM(product_weight_g < 0), 0) AS negative_weight_count,
    COALESCE(SUM(product_length_cm < 0 OR product_height_cm < 0 OR product_width_cm < 0), 0) AS negative_dimension_count
FROM products;

-- 4. Translation coverage for non-null source categories.
SELECT
    COUNT(DISTINCT p.product_category_name) AS source_category_count,
    COUNT(DISTINCT ct.product_category_name) AS matched_category_count,
    COUNT(DISTINCT CASE WHEN ct.product_category_name IS NULL THEN p.product_category_name END) AS unmatched_category_count
FROM products p
LEFT JOIN category_translation ct
    ON p.product_category_name = ct.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND p.product_category_name <> '';

-- 5. List unmatched non-null categories. Retain them as Unknown in later analysis.
SELECT DISTINCT p.product_category_name AS unmatched_category_name
FROM products p
LEFT JOIN category_translation ct
    ON p.product_category_name = ct.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND p.product_category_name <> ''
  AND ct.product_category_name IS NULL
ORDER BY unmatched_category_name;

-- 6. Every order-item product should exist in products. Expected result: 0.
SELECT COUNT(*) AS orphan_order_item_product_count
FROM order_items oi
LEFT JOIN products p ON oi.product_id = p.product_id
WHERE p.product_id IS NULL;

USE olist_rebuild;

-- Product dimension: one row per product_id.
CREATE TABLE IF NOT EXISTS products (
    product_id VARCHAR(32) NOT NULL,
    product_category_name VARCHAR(80) NULL,
    product_name_length SMALLINT UNSIGNED NULL,
    product_description_length SMALLINT UNSIGNED NULL,
    product_photos_qty TINYINT UNSIGNED NULL,
    product_weight_g INT UNSIGNED NULL,
    product_length_cm SMALLINT UNSIGNED NULL,
    product_height_cm SMALLINT UNSIGNED NULL,
    product_width_cm SMALLINT UNSIGNED NULL,
    PRIMARY KEY (product_id),
    KEY idx_products_category_name (product_category_name)
) ENGINE = InnoDB;

-- Category translation dimension: one row per Portuguese category name.
CREATE TABLE IF NOT EXISTS category_translation (
    product_category_name VARCHAR(80) NOT NULL,
    product_category_name_english VARCHAR(80) NOT NULL,
    PRIMARY KEY (product_category_name)
) ENGINE = InnoDB;

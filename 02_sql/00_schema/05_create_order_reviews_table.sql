USE olist_rebuild;

-- Review source grain: one raw review record. review_id is not unique in this dataset.
-- review_row_id is a technical primary key that preserves all imported records.
CREATE TABLE IF NOT EXISTS order_reviews (
    review_row_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    review_id VARCHAR(32) NOT NULL,
    order_id VARCHAR(32) NOT NULL,
    review_score TINYINT UNSIGNED NOT NULL,
    review_comment_title TEXT NULL,
    review_comment_message TEXT NULL,
    review_creation_date DATETIME NULL,
    review_answer_timestamp DATETIME NULL,
    PRIMARY KEY (review_row_id),
    KEY idx_order_reviews_review_id (review_id),
    KEY idx_order_reviews_order_id (order_id),
    KEY idx_order_reviews_score (review_score),
    CONSTRAINT fk_order_reviews_orders
        FOREIGN KEY (order_id) REFERENCES orders (order_id)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_unicode_ci;

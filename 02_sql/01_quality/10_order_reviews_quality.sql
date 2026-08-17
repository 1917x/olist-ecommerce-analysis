USE olist_rebuild;

-- Input table: order_reviews. Do not treat physical CSV line count as review count:
-- quoted review comments may contain line breaks.

-- 1. Row count and logical-key duplication.
SELECT
    COUNT(*) AS review_record_count,
    COUNT(DISTINCT review_id) AS distinct_review_id_count,
    COUNT(*) - COUNT(DISTINCT review_id) AS duplicate_review_id_record_count,
    COUNT(DISTINCT order_id) AS reviewed_order_count
FROM order_reviews;

-- 2. Score validity and score distribution.
SELECT
    SUM(review_score IS NULL) AS missing_review_score_count,
    SUM(review_score NOT BETWEEN 1 AND 5) AS invalid_review_score_count,
    MIN(review_score) AS minimum_review_score,
    MAX(review_score) AS maximum_review_score
FROM order_reviews;

SELECT review_score, COUNT(*) AS review_count
FROM order_reviews
GROUP BY review_score
ORDER BY review_score;

-- 3. Multiple review records per order must be retained and aggregated later.
SELECT
    COUNT(*) AS multi_review_order_count,
    MAX(review_count) AS max_reviews_per_order
FROM (
    SELECT order_id, COUNT(*) AS review_count
    FROM order_reviews
    GROUP BY order_id
    HAVING COUNT(*) > 1
) AS review_counts;

-- 4. Relationship integrity. Expected result: 0.
SELECT COUNT(*) AS orphan_review_order_count
FROM order_reviews r
LEFT JOIN orders o ON r.order_id = o.order_id
WHERE o.order_id IS NULL;

-- 5. Optional descriptive missingness and timestamp checks.
SELECT
    SUM(review_comment_title IS NULL OR review_comment_title = '') AS missing_title_count,
    SUM(review_comment_message IS NULL OR review_comment_message = '') AS missing_message_count,
    SUM(review_creation_date IS NULL) AS missing_creation_date_count,
    SUM(review_answer_timestamp IS NULL) AS missing_answer_timestamp_count,
    SUM(review_answer_timestamp < review_creation_date) AS answer_before_creation_count
FROM order_reviews;

-- Retail Sales & Customer Analytics
-- Phase 4: MySQL data quality validation
--
-- Run after 01_database_setup.sql and 02_data_import.sql.
-- This file validates the imported relational tables. It does not clean,
-- delete, update, or fabricate records.

USE retail_sales_analytics;

-- ============================================================
-- 1. Row Count Checks
-- ============================================================

SELECT 'customers' AS table_name, COUNT(*) AS actual_count, 99441 AS expected_count,
       CASE WHEN COUNT(*) = 99441 THEN 'PASS' ELSE 'REVIEW' END AS status
FROM customers
UNION ALL SELECT 'orders', COUNT(*), 99441, CASE WHEN COUNT(*) = 99441 THEN 'PASS' ELSE 'REVIEW' END FROM orders
UNION ALL SELECT 'order_items', COUNT(*), 112650, CASE WHEN COUNT(*) = 112650 THEN 'PASS' ELSE 'REVIEW' END FROM order_items
UNION ALL SELECT 'products', COUNT(*), 32951, CASE WHEN COUNT(*) = 32951 THEN 'PASS' ELSE 'REVIEW' END FROM products
UNION ALL SELECT 'sellers', COUNT(*), 3095, CASE WHEN COUNT(*) = 3095 THEN 'PASS' ELSE 'REVIEW' END FROM sellers
UNION ALL SELECT 'payments', COUNT(*), 103886, CASE WHEN COUNT(*) = 103886 THEN 'PASS' ELSE 'REVIEW' END FROM payments
UNION ALL SELECT 'reviews', COUNT(*), 99224, CASE WHEN COUNT(*) = 99224 THEN 'PASS' ELSE 'REVIEW' END FROM reviews
UNION ALL SELECT 'geolocation', COUNT(*), 19015, CASE WHEN COUNT(*) = 19015 THEN 'PASS' ELSE 'REVIEW' END FROM geolocation
UNION ALL SELECT 'product_category_translation', COUNT(*), 71, CASE WHEN COUNT(*) = 71 THEN 'PASS' ELSE 'REVIEW' END FROM product_category_translation;

-- ============================================================
-- 2. Duplicate Checks
-- ============================================================

SELECT 'customers.customer_id' AS key_checked, COUNT(*) AS duplicate_key_count
FROM (SELECT customer_id FROM customers GROUP BY customer_id HAVING COUNT(*) > 1) d
UNION ALL SELECT 'orders.order_id', COUNT(*) FROM (SELECT order_id FROM orders GROUP BY order_id HAVING COUNT(*) > 1) d
UNION ALL SELECT 'products.product_id', COUNT(*) FROM (SELECT product_id FROM products GROUP BY product_id HAVING COUNT(*) > 1) d
UNION ALL SELECT 'sellers.seller_id', COUNT(*) FROM (SELECT seller_id FROM sellers GROUP BY seller_id HAVING COUNT(*) > 1) d
UNION ALL SELECT 'order_items.order_id + order_item_id', COUNT(*) FROM (SELECT order_id, order_item_id FROM order_items GROUP BY order_id, order_item_id HAVING COUNT(*) > 1) d
UNION ALL SELECT 'payments.order_id + payment_sequential', COUNT(*) FROM (SELECT order_id, payment_sequential FROM payments GROUP BY order_id, payment_sequential HAVING COUNT(*) > 1) d
UNION ALL SELECT 'reviews.review_record_id', COUNT(*) FROM (SELECT review_record_id FROM reviews GROUP BY review_record_id HAVING COUNT(*) > 1) d
UNION ALL SELECT 'geolocation.geolocation_zip_code_prefix', COUNT(*) FROM (SELECT geolocation_zip_code_prefix FROM geolocation GROUP BY geolocation_zip_code_prefix HAVING COUNT(*) > 1) d
UNION ALL SELECT 'product_category_translation.product_category_name', COUNT(*) FROM (SELECT product_category_name FROM product_category_translation GROUP BY product_category_name HAVING COUNT(*) > 1) d;

-- Repeated review_id/order_id values are expected to require investigation,
-- not automatic deletion, because the source review table is not perfectly
-- one-review-per-order.
SELECT review_id, COUNT(*) AS row_count
FROM reviews
GROUP BY review_id
HAVING COUNT(*) > 1
ORDER BY row_count DESC, review_id;

SELECT order_id, COUNT(*) AS review_rows
FROM reviews
GROUP BY order_id
HAVING COUNT(*) > 1
ORDER BY review_rows DESC, order_id;

-- ============================================================
-- 3. NULL Checks
-- ============================================================

SELECT 'customers.customer_id' AS field_name, SUM(customer_id IS NULL) AS null_count FROM customers
UNION ALL SELECT 'customers.customer_unique_id', SUM(customer_unique_id IS NULL) FROM customers
UNION ALL SELECT 'customers.customer_zip_code_prefix', SUM(customer_zip_code_prefix IS NULL) FROM customers
UNION ALL SELECT 'customers.customer_city', SUM(customer_city IS NULL) FROM customers
UNION ALL SELECT 'customers.customer_state', SUM(customer_state IS NULL) FROM customers
UNION ALL SELECT 'orders.order_id', SUM(order_id IS NULL) FROM orders
UNION ALL SELECT 'orders.customer_id', SUM(customer_id IS NULL) FROM orders
UNION ALL SELECT 'orders.order_status', SUM(order_status IS NULL) FROM orders
UNION ALL SELECT 'orders.order_purchase_timestamp', SUM(order_purchase_timestamp IS NULL) FROM orders
UNION ALL SELECT 'orders.order_approved_at', SUM(order_approved_at IS NULL) FROM orders
UNION ALL SELECT 'orders.order_delivered_carrier_date', SUM(order_delivered_carrier_date IS NULL) FROM orders
UNION ALL SELECT 'orders.order_delivered_customer_date', SUM(order_delivered_customer_date IS NULL) FROM orders
UNION ALL SELECT 'orders.order_estimated_delivery_date', SUM(order_estimated_delivery_date IS NULL) FROM orders
UNION ALL SELECT 'order_items.order_id', SUM(order_id IS NULL) FROM order_items
UNION ALL SELECT 'order_items.product_id', SUM(product_id IS NULL) FROM order_items
UNION ALL SELECT 'order_items.seller_id', SUM(seller_id IS NULL) FROM order_items
UNION ALL SELECT 'order_items.shipping_limit_date', SUM(shipping_limit_date IS NULL) FROM order_items
UNION ALL SELECT 'order_items.price', SUM(price IS NULL) FROM order_items
UNION ALL SELECT 'order_items.freight_value', SUM(freight_value IS NULL) FROM order_items
UNION ALL SELECT 'products.product_id', SUM(product_id IS NULL) FROM products
UNION ALL SELECT 'products.product_category_name', SUM(product_category_name IS NULL) FROM products
UNION ALL SELECT 'products.product_category_name_english', SUM(product_category_name_english IS NULL) FROM products
UNION ALL SELECT 'products.product_weight_g', SUM(product_weight_g IS NULL) FROM products
UNION ALL SELECT 'products.product_length_cm', SUM(product_length_cm IS NULL) FROM products
UNION ALL SELECT 'products.product_height_cm', SUM(product_height_cm IS NULL) FROM products
UNION ALL SELECT 'products.product_width_cm', SUM(product_width_cm IS NULL) FROM products
UNION ALL SELECT 'payments.order_id', SUM(order_id IS NULL) FROM payments
UNION ALL SELECT 'payments.payment_sequential', SUM(payment_sequential IS NULL) FROM payments
UNION ALL SELECT 'payments.payment_type', SUM(payment_type IS NULL) FROM payments
UNION ALL SELECT 'payments.payment_installments', SUM(payment_installments IS NULL) FROM payments
UNION ALL SELECT 'payments.payment_value', SUM(payment_value IS NULL) FROM payments
UNION ALL SELECT 'reviews.review_id', SUM(review_id IS NULL) FROM reviews
UNION ALL SELECT 'reviews.order_id', SUM(order_id IS NULL) FROM reviews
UNION ALL SELECT 'reviews.review_score', SUM(review_score IS NULL) FROM reviews
UNION ALL SELECT 'reviews.review_creation_date', SUM(review_creation_date IS NULL) FROM reviews
UNION ALL SELECT 'reviews.review_answer_timestamp', SUM(review_answer_timestamp IS NULL) FROM reviews;

-- ============================================================
-- 4. Referential Integrity Checks
-- ============================================================

SELECT 'orders -> customers' AS relationship_name, COUNT(*) AS orphan_rows
FROM orders o LEFT JOIN customers c ON c.customer_id = o.customer_id
WHERE c.customer_id IS NULL
UNION ALL SELECT 'order_items -> orders', COUNT(*) FROM order_items i LEFT JOIN orders o ON o.order_id = i.order_id WHERE o.order_id IS NULL
UNION ALL SELECT 'order_items -> products', COUNT(*) FROM order_items i LEFT JOIN products p ON p.product_id = i.product_id WHERE p.product_id IS NULL
UNION ALL SELECT 'order_items -> sellers', COUNT(*) FROM order_items i LEFT JOIN sellers s ON s.seller_id = i.seller_id WHERE s.seller_id IS NULL
UNION ALL SELECT 'payments -> orders', COUNT(*) FROM payments p LEFT JOIN orders o ON o.order_id = p.order_id WHERE o.order_id IS NULL
UNION ALL SELECT 'reviews -> orders', COUNT(*) FROM reviews r LEFT JOIN orders o ON o.order_id = r.order_id WHERE o.order_id IS NULL;

SELECT COUNT(DISTINCT p.product_category_name) AS untranslated_distinct_categories,
       COUNT(*) AS untranslated_product_rows
FROM products p
LEFT JOIN product_category_translation t
  ON t.product_category_name = p.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND t.product_category_name IS NULL;

SELECT COUNT(DISTINCT c.customer_zip_code_prefix) AS unmatched_customer_zip_prefixes
FROM customers c
LEFT JOIN geolocation g
  ON g.geolocation_zip_code_prefix = c.customer_zip_code_prefix
WHERE g.geolocation_zip_code_prefix IS NULL;

SELECT COUNT(DISTINCT s.seller_zip_code_prefix) AS unmatched_seller_zip_prefixes
FROM sellers s
LEFT JOIN geolocation g
  ON g.geolocation_zip_code_prefix = s.seller_zip_code_prefix
WHERE g.geolocation_zip_code_prefix IS NULL;

-- ============================================================
-- 5. Range Checks
-- ============================================================

SELECT 'order_items.price < 0' AS check_name, COUNT(*) AS invalid_rows FROM order_items WHERE price < 0
UNION ALL SELECT 'order_items.freight_value < 0', COUNT(*) FROM order_items WHERE freight_value < 0
UNION ALL SELECT 'payments.payment_value < 0', COUNT(*) FROM payments WHERE payment_value < 0
UNION ALL SELECT 'payments.payment_installments < 0', COUNT(*) FROM payments WHERE payment_installments < 0
UNION ALL SELECT 'payments.payment_installments = 0', COUNT(*) FROM payments WHERE payment_installments = 0
UNION ALL SELECT 'reviews.review_score outside 1-5', COUNT(*) FROM reviews WHERE review_score NOT BETWEEN 1 AND 5
UNION ALL SELECT 'products.product_weight_g < 0', COUNT(*) FROM products WHERE product_weight_g < 0
UNION ALL SELECT 'products.product_length_cm < 0', COUNT(*) FROM products WHERE product_length_cm < 0
UNION ALL SELECT 'products.product_height_cm < 0', COUNT(*) FROM products WHERE product_height_cm < 0
UNION ALL SELECT 'products.product_width_cm < 0', COUNT(*) FROM products WHERE product_width_cm < 0;

SELECT MIN(price) AS min_price, MAX(price) AS max_price,
       MIN(freight_value) AS min_freight, MAX(freight_value) AS max_freight
FROM order_items;

SELECT MIN(payment_value) AS min_payment_value, MAX(payment_value) AS max_payment_value,
       MIN(payment_installments) AS min_installments, MAX(payment_installments) AS max_installments
FROM payments;

SELECT MIN(review_score) AS min_review_score, MAX(review_score) AS max_review_score
FROM reviews;

-- ============================================================
-- 6. Date Range Checks
-- ============================================================

SELECT 'orders.order_purchase_timestamp' AS date_field, MIN(order_purchase_timestamp) AS min_date, MAX(order_purchase_timestamp) AS max_date FROM orders
UNION ALL SELECT 'orders.order_approved_at', MIN(order_approved_at), MAX(order_approved_at) FROM orders
UNION ALL SELECT 'orders.order_delivered_carrier_date', MIN(order_delivered_carrier_date), MAX(order_delivered_carrier_date) FROM orders
UNION ALL SELECT 'orders.order_delivered_customer_date', MIN(order_delivered_customer_date), MAX(order_delivered_customer_date) FROM orders
UNION ALL SELECT 'orders.order_estimated_delivery_date', MIN(order_estimated_delivery_date), MAX(order_estimated_delivery_date) FROM orders
UNION ALL SELECT 'order_items.shipping_limit_date', MIN(shipping_limit_date), MAX(shipping_limit_date) FROM order_items
UNION ALL SELECT 'reviews.review_creation_date', MIN(review_creation_date), MAX(review_creation_date) FROM reviews
UNION ALL SELECT 'reviews.review_answer_timestamp', MIN(review_answer_timestamp), MAX(review_answer_timestamp) FROM reviews;

-- ============================================================
-- 7. Timestamp Consistency
-- ============================================================

SELECT 'approval_before_purchase' AS check_name, COUNT(*) AS anomaly_rows
FROM orders
WHERE order_approved_at IS NOT NULL
  AND order_approved_at < order_purchase_timestamp
UNION ALL SELECT 'carrier_before_purchase', COUNT(*) FROM orders
WHERE order_delivered_carrier_date IS NOT NULL
  AND order_delivered_carrier_date < order_purchase_timestamp
UNION ALL SELECT 'customer_delivery_before_purchase', COUNT(*) FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_delivered_customer_date < order_purchase_timestamp
UNION ALL SELECT 'carrier_before_approval', COUNT(*) FROM orders
WHERE order_approved_at IS NOT NULL
  AND order_delivered_carrier_date IS NOT NULL
  AND order_delivered_carrier_date < order_approved_at
UNION ALL SELECT 'customer_delivery_before_carrier', COUNT(*) FROM orders
WHERE order_delivered_carrier_date IS NOT NULL
  AND order_delivered_customer_date IS NOT NULL
  AND order_delivered_customer_date < order_delivered_carrier_date
UNION ALL SELECT 'review_creation_before_purchase', COUNT(*) FROM reviews r
JOIN orders o ON o.order_id = r.order_id
WHERE r.review_creation_date < o.order_purchase_timestamp
UNION ALL SELECT 'review_answer_before_creation', COUNT(*) FROM reviews
WHERE review_answer_timestamp < review_creation_date
UNION ALL SELECT 'review_answer_before_purchase', COUNT(*) FROM reviews r
JOIN orders o ON o.order_id = r.order_id
WHERE r.review_answer_timestamp < o.order_purchase_timestamp;

SELECT timestamp_sequence_issue, COUNT(*) AS row_count
FROM orders
GROUP BY timestamp_sequence_issue
ORDER BY timestamp_sequence_issue;

-- ============================================================
-- 8. Business Logic Checks
-- ============================================================

WITH item_totals AS (
    SELECT order_id,
           SUM(price) AS item_price_total,
           SUM(freight_value) AS freight_total,
           SUM(price + freight_value) AS item_plus_freight_total
    FROM order_items
    GROUP BY order_id
),
payment_totals AS (
    SELECT order_id,
           COUNT(*) AS payment_records,
           MAX(payment_sequential) AS max_payment_sequential,
           SUM(payment_value) AS payment_total
    FROM payments
    GROUP BY order_id
)
SELECT
    COUNT(*) AS compared_orders,
    SUM(ABS(COALESCE(p.payment_total, 0) - COALESCE(i.item_plus_freight_total, 0)) > 0.01) AS payment_total_mismatch_orders,
    MAX(ABS(COALESCE(p.payment_total, 0) - COALESCE(i.item_plus_freight_total, 0))) AS max_abs_difference
FROM item_totals i
LEFT JOIN payment_totals p ON p.order_id = i.order_id;

SELECT 'orders_without_items' AS check_name, COUNT(*) AS row_count
FROM orders o LEFT JOIN order_items i ON i.order_id = o.order_id
WHERE i.order_id IS NULL
UNION ALL SELECT 'orders_without_payments', COUNT(*) FROM orders o LEFT JOIN payments p ON p.order_id = o.order_id WHERE p.order_id IS NULL
UNION ALL SELECT 'orders_without_reviews', COUNT(*) FROM orders o LEFT JOIN reviews r ON r.order_id = o.order_id WHERE r.order_id IS NULL;

SELECT 'negative_delivery_duration' AS check_name, COUNT(*) AS anomaly_rows
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_delivered_customer_date < order_purchase_timestamp
UNION ALL SELECT 'estimated_delivery_before_purchase', COUNT(*) FROM orders
WHERE order_estimated_delivery_date < order_purchase_timestamp
UNION ALL SELECT 'delivered_after_estimated_date', COUNT(*) FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_delivered_customer_date > order_estimated_delivery_date;

WITH payment_sequence AS (
    SELECT order_id,
           COUNT(*) AS payment_records,
           MAX(payment_sequential) AS max_payment_sequential
    FROM payments
    GROUP BY order_id
)
SELECT COUNT(*) AS payment_sequence_gaps_or_duplicates
FROM payment_sequence
WHERE payment_records <> max_payment_sequential;

-- ============================================================
-- 9. Review Anomaly Investigation
-- ============================================================

-- These records help investigate the known two-row review import issue. If the
-- reviews table has 99,222 rows, check whether two of these three source
-- records were swallowed during LOAD DATA parsing.
SELECT review_record_id, review_id, order_id, review_score,
       review_comment_title, review_comment_message,
       review_creation_date, review_answer_timestamp
FROM reviews
WHERE review_id IN (
    '636b237e87574ba29654deaba9eb9797',
    '29a50943bdeaba02e4a222241a4b583a',
    'ceef71ec8c12263b2435a71d581b4716'
)
   OR review_comment_message LIKE '%29a50943bdeaba02e4a222241a4b583a%'
   OR review_comment_message LIKE '%ceef71ec8c12263b2435a71d581b4716%';

SELECT r.review_id, r.order_id, r.review_score,
       r.review_creation_date, r.review_answer_timestamp,
       o.order_status, o.order_purchase_timestamp, o.order_approved_at,
       o.order_delivered_carrier_date, o.order_delivered_customer_date,
       o.order_estimated_delivery_date
FROM reviews r
JOIN orders o ON o.order_id = r.order_id
WHERE r.review_answer_timestamp < o.order_purchase_timestamp
ORDER BY o.order_purchase_timestamp, r.review_answer_timestamp;


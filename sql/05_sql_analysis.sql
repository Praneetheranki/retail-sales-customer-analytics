-- --------------------------------------------------
-- PHASE 5 - SQL ANALYSIS
-- Retail Sales & Customer Analytics Dashboard
-- --------------------------------------------------
--
-- Database: retail_sales_analytics
--
-- This file contains read-only SQL analysis queries. It does not create,
-- update, delete, reload, or alter any data.
--
-- Revenue definitions used in this project:
-- 1. Order/payment revenue: SUM(payments.payment_value), aggregated to
--    order_id before joining to orders/customers/reviews.
-- 2. Item revenue: SUM(order_items.price), used for product, category, and
--    seller item-level performance.
-- 3. Freight value: SUM(order_items.freight_value), reported separately from
--    item revenue unless explicitly stated.
--
-- Grain warning:
-- orders, order_items, payments, and reviews have one-to-many relationships.
-- Do not directly join all child tables and aggregate payment_value without
-- pre-aggregating to the correct grain.

USE retail_sales_analytics;

-- --------------------------------------------------
-- 1. Overall Sales Performance
-- --------------------------------------------------

-- Q1: What are the overall order and payment KPIs?
-- Grain: one row for the full dataset.
-- payments is first aggregated to order_id to avoid counting multiple payment
-- rows as separate orders.
WITH payment_by_order AS (
    SELECT
        order_id,
        SUM(payment_value) AS order_payment_value
    FROM payments
    GROUP BY order_id
)
SELECT
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT o.customer_id) AS total_customer_records,
    COUNT(DISTINCT c.customer_unique_id) AS unique_customers,
    ROUND(SUM(COALESCE(pbo.order_payment_value, 0)), 2) AS total_payment_value,
    ROUND(AVG(COALESCE(pbo.order_payment_value, 0)), 2) AS average_order_value
FROM orders o
JOIN customers c
    ON c.customer_id = o.customer_id
LEFT JOIN payment_by_order pbo
    ON pbo.order_id = o.order_id;

-- --------------------------------------------------
-- 2. Sales Trends
-- --------------------------------------------------

-- Q2: How do orders and payment value trend by month and year?
-- Grain: one row per purchase month.
WITH payment_by_order AS (
    SELECT
        order_id,
        SUM(payment_value) AS order_payment_value
    FROM payments
    GROUP BY order_id
)
SELECT
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01') AS order_month,
    YEAR(o.order_purchase_timestamp) AS order_year,
    MONTH(o.order_purchase_timestamp) AS order_month_number,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(COALESCE(pbo.order_payment_value, 0)), 2) AS total_payment_value,
    ROUND(AVG(COALESCE(pbo.order_payment_value, 0)), 2) AS average_order_value
FROM orders o
LEFT JOIN payment_by_order pbo
    ON pbo.order_id = o.order_id
GROUP BY
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01'),
    YEAR(o.order_purchase_timestamp),
    MONTH(o.order_purchase_timestamp)
ORDER BY order_month;

-- Q15: Which months show peak demand?
-- Grain: one row per purchase month, ranked by order volume.
WITH monthly_orders AS (
    SELECT
        DATE_FORMAT(order_purchase_timestamp, '%Y-%m-01') AS order_month,
        COUNT(DISTINCT order_id) AS total_orders
    FROM orders
    GROUP BY DATE_FORMAT(order_purchase_timestamp, '%Y-%m-01')
)
SELECT
    order_month,
    total_orders,
    RANK() OVER (ORDER BY total_orders DESC) AS demand_rank
FROM monthly_orders
ORDER BY demand_rank, order_month;

-- --------------------------------------------------
-- 3. Product / Category Performance
-- --------------------------------------------------

-- Q3: Which product categories generate the highest item revenue and order volume?
-- Grain: one row per English product category.
-- Item revenue uses order_items.price, not payment_value.
SELECT
    COALESCE(p.product_category_name_english, 'untranslated_or_missing') AS product_category,
    COUNT(DISTINCT oi.order_id) AS orders_with_category,
    COUNT(*) AS item_lines,
    ROUND(SUM(oi.price), 2) AS item_revenue,
    ROUND(SUM(oi.freight_value), 2) AS freight_value,
    ROUND(AVG(oi.price), 2) AS average_item_price
FROM order_items oi
JOIN products p
    ON p.product_id = oi.product_id
GROUP BY COALESCE(p.product_category_name_english, 'untranslated_or_missing')
ORDER BY item_revenue DESC;

-- Q3 detail: What are the top products by item revenue?
-- Grain: one row per product_id.
SELECT
    oi.product_id,
    COALESCE(p.product_category_name_english, 'untranslated_or_missing') AS product_category,
    COUNT(DISTINCT oi.order_id) AS order_count,
    COUNT(*) AS item_lines,
    ROUND(SUM(oi.price), 2) AS item_revenue,
    ROUND(AVG(oi.price), 2) AS average_item_price,
    RANK() OVER (ORDER BY SUM(oi.price) DESC) AS product_revenue_rank
FROM order_items oi
JOIN products p
    ON p.product_id = oi.product_id
GROUP BY
    oi.product_id,
    COALESCE(p.product_category_name_english, 'untranslated_or_missing')
ORDER BY product_revenue_rank
LIMIT 25;

-- --------------------------------------------------
-- 4. Seller Performance
-- --------------------------------------------------

-- Q4: Which sellers contribute the most item revenue and orders?
-- Grain: one row per seller.
-- Seller performance uses item revenue from order_items.price.
SELECT
    oi.seller_id,
    s.seller_state,
    s.seller_city,
    COUNT(DISTINCT oi.order_id) AS seller_orders,
    COUNT(*) AS item_lines,
    ROUND(SUM(oi.price), 2) AS item_revenue,
    ROUND(SUM(oi.freight_value), 2) AS freight_value,
    ROUND(AVG(oi.price), 2) AS average_item_price,
    RANK() OVER (ORDER BY SUM(oi.price) DESC) AS seller_revenue_rank
FROM order_items oi
JOIN sellers s
    ON s.seller_id = oi.seller_id
GROUP BY
    oi.seller_id,
    s.seller_state,
    s.seller_city
ORDER BY seller_revenue_rank
LIMIT 25;

-- --------------------------------------------------
-- 5. Customer Analysis
-- --------------------------------------------------

-- Q5: What percentage of customers are repeat purchasers?
-- Grain: one row summarizing customer_unique_id behavior.
WITH orders_by_customer AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM customers c
    JOIN orders o
        ON o.customer_id = c.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS unique_customers,
    SUM(CASE WHEN order_count = 1 THEN 1 ELSE 0 END) AS one_time_customers,
    SUM(CASE WHEN order_count > 1 THEN 1 ELSE 0 END) AS repeat_customers,
    ROUND(
        100 * SUM(CASE WHEN order_count > 1 THEN 1 ELSE 0 END) / COUNT(*),
        2
    ) AS repeat_customer_percentage,
    ROUND(AVG(order_count), 2) AS average_orders_per_customer
FROM orders_by_customer;

-- Q5 detail: What does customer order frequency look like?
-- Grain: one row per order frequency bucket.
WITH orders_by_customer AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM customers c
    JOIN orders o
        ON o.customer_id = c.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    order_count,
    COUNT(*) AS customer_count
FROM orders_by_customer
GROUP BY order_count
ORDER BY order_count;

-- Customer payment contribution.
-- Grain: one row per customer_unique_id.
WITH payment_by_order AS (
    SELECT
        order_id,
        SUM(payment_value) AS order_payment_value
    FROM payments
    GROUP BY order_id
),
customer_payment AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count,
        SUM(COALESCE(pbo.order_payment_value, 0)) AS total_payment_value
    FROM customers c
    JOIN orders o
        ON o.customer_id = c.customer_id
    LEFT JOIN payment_by_order pbo
        ON pbo.order_id = o.order_id
    GROUP BY c.customer_unique_id
)
SELECT
    customer_unique_id,
    order_count,
    ROUND(total_payment_value, 2) AS total_payment_value,
    ROUND(total_payment_value / NULLIF(order_count, 0), 2) AS average_payment_per_order,
    RANK() OVER (ORDER BY total_payment_value DESC) AS customer_value_rank
FROM customer_payment
ORDER BY customer_value_rank
LIMIT 25;

-- --------------------------------------------------
-- 6. Geographic Analysis
-- --------------------------------------------------

-- Q6: Which customer states have the highest order volume?
-- Grain: one row per customer state.
WITH payment_by_order AS (
    SELECT
        order_id,
        SUM(payment_value) AS order_payment_value
    FROM payments
    GROUP BY order_id
)
SELECT
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT c.customer_unique_id) AS unique_customers,
    ROUND(SUM(COALESCE(pbo.order_payment_value, 0)), 2) AS total_payment_value
FROM customers c
JOIN orders o
    ON o.customer_id = c.customer_id
LEFT JOIN payment_by_order pbo
    ON pbo.order_id = o.order_id
GROUP BY c.customer_state
ORDER BY total_orders DESC;

-- Q6 detail: Which customer cities have the highest order volume?
-- Grain: one row per customer state/city.
SELECT
    c.customer_state,
    c.customer_city,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT c.customer_unique_id) AS unique_customers
FROM customers c
JOIN orders o
    ON o.customer_id = c.customer_id
GROUP BY
    c.customer_state,
    c.customer_city
ORDER BY total_orders DESC
LIMIT 50;

-- Customer ZIP geolocation coverage for later map visuals.
-- Grain: one row per customer state with lookup coverage counts.
SELECT
    c.customer_state,
    COUNT(DISTINCT c.customer_zip_code_prefix) AS customer_zip_prefixes,
    COUNT(DISTINCT g.geolocation_zip_code_prefix) AS matched_zip_prefixes,
    COUNT(DISTINCT c.customer_zip_code_prefix)
      - COUNT(DISTINCT g.geolocation_zip_code_prefix) AS unmatched_zip_prefixes
FROM customers c
LEFT JOIN geolocation g
    ON g.geolocation_zip_code_prefix = c.customer_zip_code_prefix
GROUP BY c.customer_state
ORDER BY unmatched_zip_prefixes DESC, customer_zip_prefixes DESC;

-- --------------------------------------------------
-- 7. Payment Analysis
-- --------------------------------------------------

-- Q7: Which payment methods are most used and highest value?
-- Grain: one row per payment type.
SELECT
    payment_type,
    COUNT(*) AS payment_records,
    COUNT(DISTINCT order_id) AS orders_with_payment_type,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(AVG(payment_value), 2) AS average_payment_value
FROM payments
GROUP BY payment_type
ORDER BY total_payment_value DESC;

-- Q8: How common are installment payments?
-- Grain: one row per installment count.
SELECT
    payment_installments,
    COUNT(*) AS payment_records,
    COUNT(DISTINCT order_id) AS order_count,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(AVG(payment_value), 2) AS average_payment_value
FROM payments
GROUP BY payment_installments
ORDER BY payment_installments;

-- --------------------------------------------------
-- 8. Review / Customer Satisfaction Analysis
-- --------------------------------------------------

-- Q9: What is the review score distribution and average review score?
-- Grain: one row per review score, plus share of all reviews.
SELECT
    review_score,
    COUNT(*) AS review_count,
    ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS review_percentage
FROM reviews
GROUP BY review_score
ORDER BY review_score;

-- Overall average review score.
-- Grain: one row for the full reviews table.
SELECT
    COUNT(*) AS total_reviews,
    ROUND(AVG(review_score), 2) AS average_review_score,
    MIN(review_score) AS lowest_review_score,
    MAX(review_score) AS highest_review_score
FROM reviews;

-- Q10: Which categories have high sales but lower review scores?
-- Grain: one row per category.
-- Reviews are first averaged at order_id. Order-category rows are deduplicated
-- so one order with multiple items in the same category does not multiply the
-- order review score within that category.
WITH order_review AS (
    SELECT
        order_id,
        AVG(review_score) AS average_order_review_score
    FROM reviews
    GROUP BY order_id
),
order_category AS (
    SELECT DISTINCT
        oi.order_id,
        COALESCE(p.product_category_name_english, 'untranslated_or_missing') AS product_category
    FROM order_items oi
    JOIN products p
        ON p.product_id = oi.product_id
),
category_sales AS (
    SELECT
        COALESCE(p.product_category_name_english, 'untranslated_or_missing') AS product_category,
        SUM(oi.price) AS item_revenue,
        COUNT(DISTINCT oi.order_id) AS order_count
    FROM order_items oi
    JOIN products p
        ON p.product_id = oi.product_id
    GROUP BY COALESCE(p.product_category_name_english, 'untranslated_or_missing')
)
SELECT
    cs.product_category,
    cs.order_count,
    ROUND(cs.item_revenue, 2) AS item_revenue,
    ROUND(AVG(ord.average_order_review_score), 2) AS average_review_score
FROM category_sales cs
JOIN order_category oc
    ON oc.product_category = cs.product_category
LEFT JOIN order_review ord
    ON ord.order_id = oc.order_id
GROUP BY
    cs.product_category,
    cs.order_count,
    cs.item_revenue
HAVING cs.order_count >= 50
ORDER BY item_revenue DESC, average_review_score ASC;

-- --------------------------------------------------
-- 9. Delivery Performance
-- --------------------------------------------------

-- Q11: How often are orders delivered late versus estimated delivery date?
-- Grain: one row for delivered orders with delivery timestamps.
SELECT
    COUNT(*) AS delivered_orders_with_delivery_date,
    SUM(CASE
        WHEN order_delivered_customer_date <= order_estimated_delivery_date THEN 1
        ELSE 0
    END) AS on_time_orders,
    SUM(CASE
        WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 1
        ELSE 0
    END) AS late_orders,
    ROUND(
        100 * SUM(CASE
            WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 1
            ELSE 0
        END) / COUNT(*),
        2
    ) AS late_delivery_percentage,
    ROUND(AVG(DATEDIFF(order_delivered_customer_date, order_purchase_timestamp)), 2) AS average_delivery_days,
    ROUND(AVG(GREATEST(DATEDIFF(order_delivered_customer_date, order_estimated_delivery_date), 0)), 2) AS average_delay_days_for_all_delivered
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;

-- Delivery performance by month.
-- Grain: one row per purchase month for delivered orders.
SELECT
    DATE_FORMAT(order_purchase_timestamp, '%Y-%m-01') AS order_month,
    COUNT(*) AS delivered_orders,
    SUM(CASE
        WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 1
        ELSE 0
    END) AS late_orders,
    ROUND(100 * SUM(CASE
        WHEN order_delivered_customer_date > order_estimated_delivery_date THEN 1
        ELSE 0
    END) / COUNT(*), 2) AS late_delivery_percentage,
    ROUND(AVG(DATEDIFF(order_delivered_customer_date, order_purchase_timestamp)), 2) AS average_delivery_days
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
GROUP BY DATE_FORMAT(order_purchase_timestamp, '%Y-%m-01')
ORDER BY order_month;

-- Q12: Does late delivery correlate with lower review scores?
-- Grain: one row per delivery timing group.
WITH order_review AS (
    SELECT
        order_id,
        AVG(review_score) AS average_order_review_score
    FROM reviews
    GROUP BY order_id
)
SELECT
    CASE
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 'late'
        WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN 'on_time_or_early'
        ELSE 'unknown'
    END AS delivery_timing_group,
    COUNT(DISTINCT o.order_id) AS delivered_orders,
    ROUND(AVG(ord.average_order_review_score), 2) AS average_review_score,
    ROUND(AVG(DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp)), 2) AS average_delivery_days
FROM orders o
LEFT JOIN order_review ord
    ON ord.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY
    CASE
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 'late'
        WHEN o.order_delivered_customer_date <= o.order_estimated_delivery_date THEN 'on_time_or_early'
        ELSE 'unknown'
    END
ORDER BY delivered_orders DESC;

-- --------------------------------------------------
-- 10. Order Status Analysis
-- --------------------------------------------------

-- Q14: Which order statuses are most common?
-- Grain: one row per order status.
SELECT
    order_status,
    COUNT(*) AS order_count,
    ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS order_percentage
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;

-- --------------------------------------------------
-- 11. Advanced Business Insights
-- --------------------------------------------------

-- Q13: Which sellers have high order volume but lower review scores?
-- Grain: one row per seller.
-- Order-seller is deduplicated before joining reviews so sellers are not
-- over-penalized by multiple item lines from the same order.
WITH order_review AS (
    SELECT
        order_id,
        AVG(review_score) AS average_order_review_score
    FROM reviews
    GROUP BY order_id
),
order_seller AS (
    SELECT DISTINCT
        order_id,
        seller_id
    FROM order_items
),
seller_sales AS (
    SELECT
        seller_id,
        COUNT(DISTINCT order_id) AS seller_orders,
        SUM(price) AS item_revenue
    FROM order_items
    GROUP BY seller_id
)
SELECT
    ss.seller_id,
    s.seller_state,
    s.seller_city,
    ss.seller_orders,
    ROUND(ss.item_revenue, 2) AS item_revenue,
    ROUND(AVG(ord.average_order_review_score), 2) AS average_review_score,
    RANK() OVER (ORDER BY ss.seller_orders DESC) AS seller_order_volume_rank
FROM seller_sales ss
JOIN sellers s
    ON s.seller_id = ss.seller_id
JOIN order_seller os
    ON os.seller_id = ss.seller_id
LEFT JOIN order_review ord
    ON ord.order_id = os.order_id
GROUP BY
    ss.seller_id,
    s.seller_state,
    s.seller_city,
    ss.seller_orders,
    ss.item_revenue
HAVING ss.seller_orders >= 50
ORDER BY average_review_score ASC, seller_orders DESC
LIMIT 25;

-- Advanced insight: category delivery performance and review score.
-- Grain: one row per product category.
WITH order_review AS (
    SELECT
        order_id,
        AVG(review_score) AS average_order_review_score
    FROM reviews
    GROUP BY order_id
),
order_category AS (
    SELECT DISTINCT
        oi.order_id,
        COALESCE(p.product_category_name_english, 'untranslated_or_missing') AS product_category
    FROM order_items oi
    JOIN products p
        ON p.product_id = oi.product_id
)
SELECT
    oc.product_category,
    COUNT(DISTINCT o.order_id) AS delivered_orders,
    SUM(CASE
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1
        ELSE 0
    END) AS late_orders,
    ROUND(100 * SUM(CASE
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1
        ELSE 0
    END) / COUNT(DISTINCT o.order_id), 2) AS late_delivery_percentage,
    ROUND(AVG(ord.average_order_review_score), 2) AS average_review_score
FROM order_category oc
JOIN orders o
    ON o.order_id = oc.order_id
LEFT JOIN order_review ord
    ON ord.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY oc.product_category
HAVING delivered_orders >= 50
ORDER BY late_delivery_percentage DESC, average_review_score ASC;

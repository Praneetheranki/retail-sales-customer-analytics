-- Retail Sales & Customer Analytics
-- Phase 4: MySQL database and relational table design
--
-- This script uses the observed cleaned CSV structures. It does not create
-- cost, profit, discount, store, or demographic fields because Olist does not
-- supply them.

CREATE DATABASE IF NOT EXISTS retail_sales_analytics
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE retail_sales_analytics;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS reviews;
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS sellers;
DROP TABLE IF EXISTS customers;
DROP TABLE IF EXISTS product_category_translation;
DROP TABLE IF EXISTS geolocation;
SET FOREIGN_KEY_CHECKS = 1;

-- One row per customer record in the cleaned source table.
CREATE TABLE customers (
    customer_id VARCHAR(32) NOT NULL,
    customer_unique_id VARCHAR(32) NOT NULL,
    customer_zip_code_prefix VARCHAR(5) NOT NULL,
    customer_city VARCHAR(100) NOT NULL,
    customer_state CHAR(2) NOT NULL,
    PRIMARY KEY (customer_id),
    INDEX idx_customers_unique_id (customer_unique_id),
    INDEX idx_customers_zip (customer_zip_code_prefix),
    INDEX idx_customers_state (customer_state)
) ENGINE=InnoDB;

-- One row per order. Operational timestamps remain nullable.
CREATE TABLE orders (
    order_id VARCHAR(32) NOT NULL,
    customer_id VARCHAR(32) NOT NULL,
    order_status VARCHAR(20) NOT NULL,
    order_purchase_timestamp DATETIME NOT NULL,
    order_approved_at DATETIME NULL,
    order_delivered_carrier_date DATETIME NULL,
    order_delivered_customer_date DATETIME NULL,
    order_estimated_delivery_date DATETIME NOT NULL,
    timestamp_sequence_issue VARCHAR(50) NOT NULL DEFAULT 'none',
    PRIMARY KEY (order_id),
    CONSTRAINT fk_orders_customer
        FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    INDEX idx_orders_customer (customer_id),
    INDEX idx_orders_purchase_date (order_purchase_timestamp),
    INDEX idx_orders_status (order_status)
) ENGINE=InnoDB;

-- One row per order-product-seller line. order_item_id is unique only within
-- an order, so the natural key is composite.
CREATE TABLE order_items (
    order_id VARCHAR(32) NOT NULL,
    order_item_id INT UNSIGNED NOT NULL,
    product_id VARCHAR(32) NOT NULL,
    seller_id VARCHAR(32) NOT NULL,
    shipping_limit_date DATETIME NOT NULL,
    price DECIMAL(12,2) NOT NULL,
    freight_value DECIMAL(12,2) NOT NULL,
    PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT fk_items_order
        FOREIGN KEY (order_id) REFERENCES orders(order_id),
    INDEX idx_items_product (product_id),
    INDEX idx_items_seller (seller_id),
    INDEX idx_items_shipping_date (shipping_limit_date),
    CONSTRAINT chk_items_price_nonnegative CHECK (price >= 0),
    CONSTRAINT chk_items_freight_nonnegative CHECK (freight_value >= 0)
) ENGINE=InnoDB;

-- One row per product. The source spelling "lenght" is preserved.
CREATE TABLE products (
    product_id VARCHAR(32) NOT NULL,
    product_category_name VARCHAR(100) NULL,
    product_name_lenght SMALLINT UNSIGNED NULL,
    product_description_lenght SMALLINT UNSIGNED NULL,
    product_photos_qty SMALLINT UNSIGNED NULL,
    product_weight_g DECIMAL(10,2) NULL,
    product_length_cm DECIMAL(8,2) NULL,
    product_height_cm DECIMAL(8,2) NULL,
    product_width_cm DECIMAL(8,2) NULL,
    product_category_name_english VARCHAR(100) NULL,
    PRIMARY KEY (product_id),
    INDEX idx_products_category (product_category_name),
    INDEX idx_products_category_english (product_category_name_english),
    CONSTRAINT chk_products_weight_nonnegative CHECK (product_weight_g IS NULL OR product_weight_g >= 0),
    CONSTRAINT chk_products_length_nonnegative CHECK (product_length_cm IS NULL OR product_length_cm >= 0),
    CONSTRAINT chk_products_height_nonnegative CHECK (product_height_cm IS NULL OR product_height_cm >= 0),
    CONSTRAINT chk_products_width_nonnegative CHECK (product_width_cm IS NULL OR product_width_cm >= 0)
) ENGINE=InnoDB;

-- One row per seller.
CREATE TABLE sellers (
    seller_id VARCHAR(32) NOT NULL,
    seller_zip_code_prefix VARCHAR(5) NOT NULL,
    seller_city VARCHAR(100) NOT NULL,
    seller_state CHAR(2) NOT NULL,
    PRIMARY KEY (seller_id),
    INDEX idx_sellers_zip (seller_zip_code_prefix),
    INDEX idx_sellers_state (seller_state)
) ENGINE=InnoDB;

-- One row per payment record. payment_sequential repeats across orders, so
-- the composite key is used instead of inventing a business key.
CREATE TABLE payments (
    order_id VARCHAR(32) NOT NULL,
    payment_sequential SMALLINT UNSIGNED NOT NULL,
    payment_type VARCHAR(20) NOT NULL,
    payment_installments SMALLINT UNSIGNED NOT NULL,
    payment_value DECIMAL(12,2) NOT NULL,
    PRIMARY KEY (order_id, payment_sequential),
    CONSTRAINT fk_payments_order
        FOREIGN KEY (order_id) REFERENCES orders(order_id),
    INDEX idx_payments_type (payment_type),
    CONSTRAINT chk_payments_value_nonnegative CHECK (payment_value >= 0)
) ENGINE=InnoDB;

-- review_id is not unique in the cleaned source (repeated values were
-- observed), so this table uses a technical surrogate while retaining the
-- source review_id for traceability.
CREATE TABLE reviews (
    review_record_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    review_id VARCHAR(32) NOT NULL,
    order_id VARCHAR(32) NOT NULL,
    review_score TINYINT UNSIGNED NOT NULL,
    review_comment_title TEXT NULL,
    review_comment_message TEXT NULL,
    review_creation_date DATETIME NOT NULL,
    review_answer_timestamp DATETIME NOT NULL,
    PRIMARY KEY (review_record_id),
    CONSTRAINT fk_reviews_order
        FOREIGN KEY (order_id) REFERENCES orders(order_id),
    INDEX idx_reviews_source_id (review_id),
    INDEX idx_reviews_order (order_id),
    CONSTRAINT chk_reviews_score CHECK (review_score BETWEEN 1 AND 5)
) ENGINE=InnoDB;

-- One row per Portuguese category mapping.
-- Products.category is intentionally not an FK: two observed product
-- categories have no translation row and must remain retained.
CREATE TABLE product_category_translation (
    product_category_name VARCHAR(100) NOT NULL,
    product_category_name_english VARCHAR(100) NOT NULL,
    PRIMARY KEY (product_category_name),
    INDEX idx_translation_english (product_category_name_english)
) ENGINE=InnoDB;

-- This is the processed one-row-per-ZIP lookup, not the raw observation table.
-- Customer/seller ZIPs are indexed in their own tables but are not FKs because
-- 157 customer and 7 seller ZIP prefixes have no lookup match.
CREATE TABLE geolocation (
    geolocation_zip_code_prefix VARCHAR(5) NOT NULL,
    geolocation_lat DECIMAL(10,7) NOT NULL,
    geolocation_lng DECIMAL(10,7) NOT NULL,
    geolocation_city VARCHAR(100) NOT NULL,
    geolocation_state CHAR(2) NOT NULL,
    PRIMARY KEY (geolocation_zip_code_prefix),
    INDEX idx_geo_state (geolocation_state)
) ENGINE=InnoDB;

-- order_items references products and sellers, so add those tables' FKs after
-- all referenced tables exist. This keeps the table creation order readable.
ALTER TABLE order_items
    ADD CONSTRAINT fk_items_product
        FOREIGN KEY (product_id) REFERENCES products(product_id),
    ADD CONSTRAINT fk_items_seller
        FOREIGN KEY (seller_id) REFERENCES sellers(seller_id);

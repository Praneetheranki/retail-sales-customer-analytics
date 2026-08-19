-- Phase 4 data import instructions
--
-- Replace E:/Retail sales & customer Analystic Dashboard/data/cleaned and E:/Retail sales & customer Analystic Dashboard/data/processed with the local folders
-- containing the cleaned files. Use forward slashes in Windows paths, for
-- example C:/portfolio/retail-sales-customer-analytics/data/cleaned.
-- Do not commit personal absolute paths or credentials to GitHub.
--
-- MySQL Workbench: enable Preferences > SQL Editor > "LOAD DATA LOCAL INFILE"
-- (wording varies by version), then run this script after 01_database_setup.sql.
-- MySQL command line: start with --local-infile=1, for example:
-- mysql --local-infile=1 -u <username> -p retail_sales_analytics
-- Then execute this file from the MySQL client with SOURCE /path/to/02_data_import.sql;

USE retail_sales_analytics;
SET FOREIGN_KEY_CHECKS = 0;

LOAD DATA LOCAL INFILE 'E:/Retail sales & customer Analystic Dashboard/data/cleaned/olist_customers_dataset.csv'
INTO TABLE customers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state);

LOAD DATA LOCAL INFILE 'E:/Retail sales & customer Analystic Dashboard/data/cleaned/olist_orders_dataset.csv'
INTO TABLE orders
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(order_id, customer_id, order_status, order_purchase_timestamp,
 @order_approved_at, @order_delivered_carrier_date,
 @order_delivered_customer_date, order_estimated_delivery_date,
 timestamp_sequence_issue)
SET order_approved_at = NULLIF(@order_approved_at, ''),
    order_delivered_carrier_date = NULLIF(@order_delivered_carrier_date, ''),
    order_delivered_customer_date = NULLIF(@order_delivered_customer_date, '');

LOAD DATA LOCAL INFILE 'E:/Retail sales & customer Analystic Dashboard/data/cleaned/olist_products_dataset.csv'
INTO TABLE products
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(product_id, @product_category_name, @product_name_lenght,
 @product_description_lenght, @product_photos_qty, @product_weight_g,
 @product_length_cm, @product_height_cm, @product_width_cm,
 @product_category_name_english)
SET product_category_name = NULLIF(@product_category_name, ''),
    product_name_lenght = NULLIF(@product_name_lenght, ''),
    product_description_lenght = NULLIF(@product_description_lenght, ''),
    product_photos_qty = NULLIF(@product_photos_qty, ''),
    product_weight_g = NULLIF(@product_weight_g, ''),
    product_length_cm = NULLIF(@product_length_cm, ''),
    product_height_cm = NULLIF(@product_height_cm, ''),
    product_width_cm = NULLIF(@product_width_cm, ''),
    product_category_name_english = NULLIF(@product_category_name_english, '');

LOAD DATA LOCAL INFILE 'E:/Retail sales & customer Analystic Dashboard/data/cleaned/olist_sellers_dataset.csv'
INTO TABLE sellers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(seller_id, seller_zip_code_prefix, seller_city, seller_state);

LOAD DATA LOCAL INFILE 'E:/Retail sales & customer Analystic Dashboard/data/cleaned/product_category_name_translation.csv'
INTO TABLE product_category_translation
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(product_category_name, product_category_name_english);

LOAD DATA LOCAL INFILE 'E:/Retail sales & customer Analystic Dashboard/data/processed/olist_geolocation_lookup.csv'
INTO TABLE geolocation
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(geolocation_zip_code_prefix, geolocation_lat, geolocation_lng,
 geolocation_city, geolocation_state);

LOAD DATA LOCAL INFILE 'E:/Retail sales & customer Analystic Dashboard/data/cleaned/olist_order_items_dataset.csv'
INTO TABLE order_items
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(order_id, order_item_id, product_id, seller_id, shipping_limit_date,
 price, freight_value);

LOAD DATA LOCAL INFILE 'E:/Retail sales & customer Analystic Dashboard/data/cleaned/olist_order_payments_dataset.csv'
INTO TABLE payments
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(order_id, payment_sequential, payment_type, payment_installments,
 payment_value);

-- review_record_id is omitted intentionally; MySQL assigns the technical key.
LOAD DATA LOCAL INFILE 'E:/Retail sales & customer Analystic Dashboard/data/cleaned/olist_order_reviews_dataset.csv'
INTO TABLE reviews
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(review_id, order_id, review_score, @review_comment_title,
 @review_comment_message, review_creation_date, review_answer_timestamp)
SET review_comment_title = NULLIF(@review_comment_title, ''),
    review_comment_message = NULLIF(@review_comment_message, '');

SET FOREIGN_KEY_CHECKS = 1;

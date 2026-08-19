# Olist Data Dictionary

This dictionary explains the most important raw columns in beginner-friendly language. The descriptions refer to the original files in `data/raw/`; column names and values have not been changed.

## Table grain

| File | One row represents |
|---|---|
| `olist_orders_dataset.csv` | One customer order. |
| `olist_order_items_dataset.csv` | One product line within an order. The combination of `order_id` and `order_item_id` is the candidate line identifier. |
| `olist_customers_dataset.csv` | One order-specific customer record. `customer_unique_id` can identify the same underlying customer across orders. |
| `olist_products_dataset.csv` | One product. |
| `olist_sellers_dataset.csv` | One seller. |
| `olist_order_payments_dataset.csv` | One payment record for an order; an order may have more than one payment row. |
| `olist_order_reviews_dataset.csv` | One review record associated with an order; an order can have more than one review row in the raw data. |
| `olist_geolocation_dataset.csv` | One geolocation observation for a ZIP-code prefix; ZIP prefixes are repeated. |
| `product_category_name_translation.csv` | One Portuguese product-category label and its English translation. |

## Orders

| Column | Meaning |
|---|---|
| `order_id` | Unique identifier for an order in the orders file. |
| `customer_id` | Customer identifier associated with this order record. |
| `order_status` | Operational state such as delivered, shipped, canceled, or unavailable. |
| `order_purchase_timestamp` | Date and time when the order was placed. |
| `order_approved_at` | Date and time when payment/order approval was recorded. |
| `order_delivered_carrier_date` | Date and time the order was handed to the carrier, when available. |
| `order_delivered_customer_date` | Date and time the customer delivery was recorded, when available. |
| `order_estimated_delivery_date` | Estimated delivery date. |

## Order items

| Column | Meaning |
|---|---|
| `order_id` | Links an item line to an order. |
| `order_item_id` | Item sequence number within an order, not a globally unique ID. |
| `product_id` | Links the item to the product file. |
| `seller_id` | Links the item to the seller file. |
| `shipping_limit_date` | Seller shipping deadline recorded for the item. |
| `price` | Item price recorded in the source. This is revenue-related, not product cost or profit. |
| `freight_value` | Freight amount recorded for the item. |

## Customers and geography

| Column | Meaning |
|---|---|
| `customer_id` | Order-specific customer key used by the orders file. |
| `customer_unique_id` | Anonymised identifier useful for identifying repeat purchasing across order records. |
| `customer_zip_code_prefix` | Customer ZIP-code prefix. |
| `customer_city` | Customer city. |
| `customer_state` | Customer Brazilian state abbreviation. |
| `geolocation_zip_code_prefix` | ZIP-code prefix in the geolocation lookup. It is not unique in that file. |
| `geolocation_lat`, `geolocation_lng` | Latitude and longitude observations. |
| `geolocation_city`, `geolocation_state` | City and state associated with the geolocation observation. |

## Products and categories

| Column | Meaning |
|---|---|
| `product_id` | Unique product identifier in the products file. |
| `product_category_name` | Product category in the source language (Portuguese). |
| `product_category_name_english` | English category label from the separate translation file. |
| `product_name_lenght` | Source column spelling; length of the product name. |
| `product_description_lenght` | Source column spelling; length of the product description. |
| `product_photos_qty` | Number of product photos recorded. |
| `product_weight_g` | Product weight in grams. |
| `product_length_cm`, `product_height_cm`, `product_width_cm` | Product dimensions in centimetres. |

## Sellers, payments, and reviews

| File / column | Meaning |
|---|---|
| `seller_id` | Unique seller identifier in the sellers file. |
| `seller_zip_code_prefix`, `seller_city`, `seller_state` | Seller location attributes. |
| `payment_sequential` | Sequence number when an order has multiple payment records. |
| `payment_type` | Payment method such as credit card, boleto, voucher, or debit card. |
| `payment_installments` | Number of installments recorded for the payment. |
| `payment_value` | Payment amount recorded in the source. |
| `review_id` | Review identifier candidate; repeated values were observed during profiling and should be validated before enforcing uniqueness. |
| `review_score` | Customer review score from 1 to 5. |
| `review_comment_title`, `review_comment_message` | Optional review text fields with substantial missingness. |
| `review_creation_date`, `review_answer_timestamp` | Review creation and response timestamps. |

## Fields the dataset does not contain

There is no direct product cost, profit, discount, customer demographic information, or physical store ID. These fields must not be invented. Revenue, freight, orders, customer behavior, seller performance, delivery, payments, reviews, geography, and time trends can be analyzed from the supplied fields.


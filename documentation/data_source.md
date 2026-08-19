# Olist Brazilian E-Commerce Public Dataset

## Dataset and source

- **Dataset:** Brazilian E-Commerce Public Dataset by Olist
- **Original source:** Olist, published through Kaggle
- **Source/download location:** https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
- **Acquisition date:** 2026-08-18
- **License:** CC BY-NC-SA 4.0, as stated on the Kaggle dataset page. Portfolio use should include attribution and remain non-commercial unless separate permission is obtained.
- **Raw-data policy:** The CSV files in `data/raw/` are preserved as downloaded. No cleaning, transformation, renaming, or value replacement has been performed.

## Downloaded files

The archive contained the following original filenames. File sizes are the downloaded byte sizes.

| File | Rows | Columns | Size | Description |
|---|---:|---:|---:|---|
| `olist_customers_dataset.csv` | 99,441 | 5 | 9,033,957 bytes | Customer-to-order identifier mapping and customer location. |
| `olist_geolocation_dataset.csv` | 1,000,163 | 5 | 61,273,883 bytes | ZIP-prefix geolocation, latitude/longitude, city, and state. |
| `olist_order_items_dataset.csv` | 112,650 | 7 | 15,438,671 bytes | Item-level sales transactions, products, sellers, prices, freight, and shipping-limit dates. |
| `olist_order_payments_dataset.csv` | 103,886 | 5 | 5,777,138 bytes | Payment method, sequence, installments, and payment value by order. |
| `olist_order_reviews_dataset.csv` | 99,224 | 7 | 14,451,670 bytes | Review scores, optional text, and review timestamps. |
| `olist_orders_dataset.csv` | 99,441 | 8 | 17,654,914 bytes | Order status and purchase, approval, delivery, and estimated-delivery timestamps. |
| `olist_products_dataset.csv` | 32,951 | 9 | 2,379,446 bytes | Product category and physical/product-description attributes. |
| `olist_sellers_dataset.csv` | 3,095 | 4 | 174,703 bytes | Seller identifier and seller location. |
| `product_category_name_translation.csv` | 71 | 2 | 2,613 bytes | Portuguese-to-English product-category translation. |

## Basic inspection (raw values only)

### Column names and inferred sample types

Types below are simple inferences from the first 100 non-header records. They are not cleaning decisions or final database types.

| File | Columns | Inferred types / date columns |
|---|---|---|
| Customers | `customer_id`, `customer_unique_id`, `customer_zip_code_prefix`, `customer_city`, `customer_state` | IDs/text; ZIP prefix integer-like; no date columns |
| Geolocation | `geolocation_zip_code_prefix`, `geolocation_lat`, `geolocation_lng`, `geolocation_city`, `geolocation_state` | ZIP prefix integer-like; latitude/longitude numeric-like; remaining text; no date columns |
| Order items | `order_id`, `order_item_id`, `product_id`, `seller_id`, `shipping_limit_date`, `price`, `freight_value` | IDs/text; item ID integer-like; shipping-limit date/datetime; price/freight numeric-like |
| Payments | `order_id`, `payment_sequential`, `payment_type`, `payment_installments`, `payment_value` | Order ID/text; sequence/installments integer-like; payment value numeric-like |
| Reviews | `review_id`, `order_id`, `review_score`, `review_comment_title`, `review_comment_message`, `review_creation_date`, `review_answer_timestamp` | IDs/text; score integer-like; review creation/answer datetime-like |
| Orders | `order_id`, `customer_id`, `order_status`, `order_purchase_timestamp`, `order_approved_at`, `order_delivered_carrier_date`, `order_delivered_customer_date`, `order_estimated_delivery_date` | IDs/text; all five timestamp/date fields datetime-like |
| Products | `product_id`, `product_category_name`, `product_name_lenght`, `product_description_lenght`, `product_photos_qty`, `product_weight_g`, `product_length_cm`, `product_height_cm`, `product_width_cm` | Product/category text; remaining fields integer-like |
| Sellers | `seller_id`, `seller_zip_code_prefix`, `seller_city`, `seller_state` | Seller ID/text; ZIP prefix integer-like; remaining text; no date columns |
| Category translation | `product_category_name`, `product_category_name_english` | Text; no date columns |

### Missing values

Blank-field counts from the original CSVs:

| File | Missing fields and counts |
|---|---|
| Customers | None detected |
| Geolocation | None detected |
| Order items | None detected |
| Payments | None detected |
| Reviews | `review_comment_title`: 87,658; `review_comment_message`: 58,274 |
| Orders | `order_approved_at`: 160; `order_delivered_carrier_date`: 1,783; `order_delivered_customer_date`: 2,965 |
| Products | `product_category_name`: 610; `product_name_lenght`: 610; `product_description_lenght`: 610; `product_photos_qty`: 610; `product_weight_g`: 2; `product_length_cm`: 2; `product_height_cm`: 2; `product_width_cm`: 2 |
| Sellers | None detected |
| Category translation | None detected |

### Duplicate inspection

Duplicate counts below are exact duplicate full rows, except where an ID uniqueness result is explicitly stated.

| File | Duplicate observation |
|---|---|
| Customers | 0 duplicate full rows. `customer_id` is unique (99,441); `customer_unique_id` has 96,096 unique values and 3,345 repeated occurrences, so it is not the row key. |
| Geolocation | 261,831 duplicate full rows. This file is not expected to have one row per ZIP prefix. |
| Order items | 0 duplicate full rows. `order_id` repeats because an order may contain multiple items; `order_item_id` repeats across orders and is not globally unique. |
| Payments | 0 duplicate full rows. `order_id` repeats because an order may have multiple payment records. |
| Reviews | 0 duplicate full rows. `review_id` has 98,410 unique values with 814 repeated occurrences; `order_id` also repeats. |
| Orders | 0 duplicate full rows. `order_id` is unique (99,441). |
| Products | 0 duplicate full rows. `product_id` is unique (32,951). |
| Sellers | 0 duplicate full rows. `seller_id` is unique (3,095). |
| Category translation | 0 duplicate full rows detected. |

## Potential keys and relationships

These are candidate relationships for later modeling; no constraints or tables have been created in this phase.

| Table/file | Potential primary key | Potential foreign keys |
|---|---|---|
| Orders | `order_id` | `customer_id` → Customers; `order_id` → items, payments, reviews |
| Customers | `customer_id` | `customer_unique_id` identifies a customer across order-specific records; ZIP prefix can link to geolocation by prefix |
| Order items | Composite (`order_id`, `order_item_id`) | `order_id` → Orders; `product_id` → Products; `seller_id` → Sellers |
| Payments | Composite (`order_id`, `payment_sequential`) | `order_id` → Orders |
| Reviews | `review_id` is a candidate key but repeats were observed; validate before enforcing | `order_id` → Orders |
| Products | `product_id` | `product_category_name` → Category translation (Portuguese category name) |
| Sellers | `seller_id` | ZIP prefix can link to geolocation by prefix |
| Geolocation | No single-row key observed | ZIP prefix is a lookup attribute, not a unique key |
| Category translation | `product_category_name` appears to be the lookup key | Used by Products |

## Important dataset limitations

The dataset does **not** directly provide:

- product cost;
- profit;
- discount;
- customer demographics such as age, gender, or income; or
- a physical store ID.

Accordingly, this project will not create fake cost or profit values, claim observed discount impact, claim unsupported demographic findings, or present fake store-performance analysis. Revenue, orders, average order value, customer behavior, repeat customers, product/category performance, seller performance, delivery performance and delays, freight/revenue analysis, payment methods, review scores, regional/geographical performance, and monthly/yearly trends are supported by the raw data.

## Obvious issues to carry into the cleaning phase

- Several operational timestamps are legitimately blank for orders that were not approved or delivered.
- Product category and product attribute fields contain missing values.
- Review text is highly sparse and should not be treated as a complete text field.
- Orders, items, payments, and reviews have different grains; joining them without aggregation can double-count revenue or payment values.
- `customer_id` is order-specific in the source model, while `customer_unique_id` is the better candidate for repeat-customer analysis.
- Geolocation contains repeated ZIP-prefix rows and requires an explicit lookup strategy later.
- The source contains Portuguese category names, with a separate translation lookup.


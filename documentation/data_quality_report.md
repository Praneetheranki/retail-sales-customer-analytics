# Data Quality Report

This report profiles the nine original Olist CSV files in `data/raw/` using pandas. The raw files were read-only inputs; no values, headers, rows, or files were changed.

## 1. Dataset Overview

The dataset is an anonymised Brazilian marketplace dataset. It contains separate order, order-item, customer, product, seller, payment, review, geolocation, and category-translation files. The files have different grains and must not be joined directly without considering aggregation.

## 2. File-Level Summary

| File | Rows | Columns | Purpose |
|---|---:|---:|---|
| `olist_customers_dataset.csv` | 99,441 | 5 | Customer-to-order identifier mapping and customer location. |
| `olist_geolocation_dataset.csv` | 1,000,163 | 5 | ZIP-prefix geolocation lookup data. |
| `olist_order_items_dataset.csv` | 112,650 | 7 | Item-level sales transactions, sellers, products, prices, and freight. |
| `olist_order_payments_dataset.csv` | 103,886 | 5 | Payment methods, installments, and payment values by order. |
| `olist_order_reviews_dataset.csv` | 99,224 | 7 | Review scores, optional text, and review timestamps. |
| `olist_orders_dataset.csv` | 99,441 | 8 | Order status and order, approval, delivery, and estimate timestamps. |
| `olist_products_dataset.csv` | 32,951 | 9 | Product category and physical/product-description attributes. |
| `olist_sellers_dataset.csv` | 3,095 | 4 | Seller identifiers and seller locations. |
| `product_category_name_translation.csv` | 71 | 2 | Portuguese-to-English product-category lookup. |

## 3. Column-Level Profiling

Null percentage is calculated as null cells divided by rows. Unique counts exclude nulls. Example values are shown only to make the raw shape understandable.

### `olist_customers_dataset.csv`

| Column | Data type | Null count | Null % | Unique count | Example values |
|---|---|---:|---:|---:|---|
| `customer_id` | `str` | 0 | 0.00% | 99,441 | 06b8999e2fba1a1fbc88172c00ba8bc7, 18955e83d337fd6b2def6b18a428ac77, 4e7b3e00288586ebd08712fdd0374a03 |
| `customer_unique_id` | `str` | 0 | 0.00% | 96,096 | 861eff4711a542e4b93843c6dd7febb0, 290c77bc529b7ac935b93aa66c333dc3, 060e732b5b29e8181a18229c7b0b2b5e |
| `customer_zip_code_prefix` | `int64` | 0 | 0.00% | 14,994 | 14409, 9790, 1151 |
| `customer_city` | `str` | 0 | 0.00% | 4,119 | franca, sao bernardo do campo, sao paulo |
| `customer_state` | `str` | 0 | 0.00% | 27 | SP, SP, SP |

### `olist_geolocation_dataset.csv`

| Column | Data type | Null count | Null % | Unique count | Example values |
|---|---|---:|---:|---:|---|
| `geolocation_zip_code_prefix` | `int64` | 0 | 0.00% | 19,015 | 1037, 1046, 1046 |
| `geolocation_lat` | `float64` | 0 | 0.00% | 717,360 | -23.54562128115268, -23.54608112703553, -23.54612896641469 |
| `geolocation_lng` | `float64` | 0 | 0.00% | 717,613 | -46.63929204800168, -46.64482029837157, -46.64295148361138 |
| `geolocation_city` | `str` | 0 | 0.00% | 8,011 | sao paulo, sao paulo, sao paulo |
| `geolocation_state` | `str` | 0 | 0.00% | 27 | SP, SP, SP |

### `olist_order_items_dataset.csv`

| Column | Data type | Null count | Null % | Unique count | Example values |
|---|---|---:|---:|---:|---|
| `order_id` | `str` | 0 | 0.00% | 98,666 | 00010242fe8c5a6d1ba2dd792cb16214, 00018f77f2f0320c557190d7a144bdd3, 000229ec398224ef6ca0657da4fc703e |
| `order_item_id` | `int64` | 0 | 0.00% | 21 | 1, 1, 1 |
| `product_id` | `str` | 0 | 0.00% | 32,951 | 4244733e06e7ecb4970a6e2683c13e61, e5f2d52b802189ee658865ca93d83a8f, c777355d18b72b67abbeef9df44fd0fd |
| `seller_id` | `str` | 0 | 0.00% | 3,095 | 48436dade18ac8b2bce089ec2a041202, dd7ddc04e1b6c2c614352b383efe2d36, 5b51032eddd242adc84c38acab88f23d |
| `shipping_limit_date` | `datetime64[us]` | 0 | 0.00% | 93,318 | 2017-09-19 09:45:35, 2017-05-03 11:05:13, 2018-01-18 14:48:30 |
| `price` | `float64` | 0 | 0.00% | 5,968 | 58.9, 239.9, 199.0 |
| `freight_value` | `float64` | 0 | 0.00% | 6,999 | 13.29, 19.93, 17.87 |

### `olist_order_payments_dataset.csv`

| Column | Data type | Null count | Null % | Unique count | Example values |
|---|---|---:|---:|---:|---|
| `order_id` | `str` | 0 | 0.00% | 99,440 | b81ef226f3fe1789b1e8b2acac839d17, a9810da82917af2d9aefd1278f1dcfa0, 25e8ea4e93396b6fa0d3dd708e76c1bd |
| `payment_sequential` | `int64` | 0 | 0.00% | 29 | 1, 1, 1 |
| `payment_type` | `str` | 0 | 0.00% | 5 | credit_card, credit_card, credit_card |
| `payment_installments` | `int64` | 0 | 0.00% | 24 | 8, 1, 1 |
| `payment_value` | `float64` | 0 | 0.00% | 29,077 | 99.33, 24.39, 65.71 |

### `olist_order_reviews_dataset.csv`

| Column | Data type | Null count | Null % | Unique count | Example values |
|---|---|---:|---:|---:|---|
| `review_id` | `str` | 0 | 0.00% | 98,410 | 7bc2406110b926393aa56f80a40eba40, 80e641a11e56f04c1ad469d5645fdfde, 228ce5500dc1d8e020d8d1322874b6f0 |
| `order_id` | `str` | 0 | 0.00% | 98,673 | 73fc7af87114b39712e6da79b0a377eb, a548910a1c6147796b98fdf73dbeba33, f9e4b658b201a9f2ecdecbb34bed034b |
| `review_score` | `int64` | 0 | 0.00% | 5 | 4, 5, 5 |
| `review_comment_title` | `str` | 87,656 | 88.34% | 4,527 | recomendo, Super recomendo, Não chegou meu produto  |
| `review_comment_message` | `str` | 58,247 | 58.70% | 36,159 | Recebi bem antes do prazo estipulado., Parabéns lojas lannister adorei comprar pela Internet seguro e prático Parabéns a todos feliz Páscoa, aparelho eficiente. no site a marca do aparelho esta impresso como 3desinfector e ao chegar esta com outro nome...atualizar com a marca correta uma vez que é o mesmo aparelho |
| `review_creation_date` | `datetime64[us]` | 0 | 0.00% | 636 | 2018-01-18 00:00:00, 2018-03-10 00:00:00, 2018-02-17 00:00:00 |
| `review_answer_timestamp` | `datetime64[us]` | 0 | 0.00% | 98,248 | 2018-01-18 21:46:59, 2018-03-11 03:05:13, 2018-02-18 14:36:24 |

### `olist_orders_dataset.csv`

| Column | Data type | Null count | Null % | Unique count | Example values |
|---|---|---:|---:|---:|---|
| `order_id` | `str` | 0 | 0.00% | 99,441 | e481f51cbdc54678b7cc49136f2d6af7, 53cdb2fc8bc7dce0b6741e2150273451, 47770eb9100c2d0c44946d9cf07ec65d |
| `customer_id` | `str` | 0 | 0.00% | 99,441 | 9ef432eb6251297304e76186b10a928d, b0830fb4747a6c6d20dea0b8c802d7ef, 41ce2a54c0b03bf3443c3d931a367089 |
| `order_status` | `str` | 0 | 0.00% | 8 | delivered, delivered, delivered |
| `order_purchase_timestamp` | `datetime64[us]` | 0 | 0.00% | 98,875 | 2017-10-02 10:56:33, 2018-07-24 20:41:37, 2018-08-08 08:38:49 |
| `order_approved_at` | `datetime64[us]` | 160 | 0.16% | 90,733 | 2017-10-02 11:07:15, 2018-07-26 03:24:27, 2018-08-08 08:55:23 |
| `order_delivered_carrier_date` | `datetime64[us]` | 1,783 | 1.79% | 81,018 | 2017-10-04 19:55:00, 2018-07-26 14:31:00, 2018-08-08 13:50:00 |
| `order_delivered_customer_date` | `datetime64[us]` | 2,965 | 2.98% | 95,664 | 2017-10-10 21:25:13, 2018-08-07 15:27:45, 2018-08-17 18:06:29 |
| `order_estimated_delivery_date` | `datetime64[us]` | 0 | 0.00% | 459 | 2017-10-18 00:00:00, 2018-08-13 00:00:00, 2018-09-04 00:00:00 |

### `olist_products_dataset.csv`

| Column | Data type | Null count | Null % | Unique count | Example values |
|---|---|---:|---:|---:|---|
| `product_id` | `str` | 0 | 0.00% | 32,951 | 1e9e8ef04dbcff4541ed26657ea517e5, 3aa071139cb16b67ca9e5dea641aaa2f, 96bd76ec8810374ed1b65e291975717f |
| `product_category_name` | `str` | 610 | 1.85% | 73 | perfumaria, artes, esporte_lazer |
| `product_name_lenght` | `float64` | 610 | 1.85% | 66 | 40.0, 44.0, 46.0 |
| `product_description_lenght` | `float64` | 610 | 1.85% | 2,960 | 287.0, 276.0, 250.0 |
| `product_photos_qty` | `float64` | 610 | 1.85% | 19 | 1.0, 1.0, 1.0 |
| `product_weight_g` | `float64` | 2 | 0.01% | 2,204 | 225.0, 1000.0, 154.0 |
| `product_length_cm` | `float64` | 2 | 0.01% | 99 | 16.0, 30.0, 18.0 |
| `product_height_cm` | `float64` | 2 | 0.01% | 102 | 10.0, 18.0, 9.0 |
| `product_width_cm` | `float64` | 2 | 0.01% | 95 | 14.0, 20.0, 15.0 |

### `olist_sellers_dataset.csv`

| Column | Data type | Null count | Null % | Unique count | Example values |
|---|---|---:|---:|---:|---|
| `seller_id` | `str` | 0 | 0.00% | 3,095 | 3442f8959a84dea7ee197c632cb2df15, d1b65fc7debc3361ea86b5f14c68d2e2, ce3ad9de960102d0677a81f5d0bb7b2d |
| `seller_zip_code_prefix` | `int64` | 0 | 0.00% | 2,246 | 13023, 13844, 20031 |
| `seller_city` | `str` | 0 | 0.00% | 611 | campinas, mogi guacu, rio de janeiro |
| `seller_state` | `str` | 0 | 0.00% | 23 | SP, SP, RJ |

### `product_category_name_translation.csv`

| Column | Data type | Null count | Null % | Unique count | Example values |
|---|---|---:|---:|---:|---|
| `product_category_name` | `str` | 0 | 0.00% | 71 | beleza_saude, informatica_acessorios, automotivo |
| `product_category_name_english` | `str` | 0 | 0.00% | 71 | health_beauty, computers_accessories, auto |

## 4. Duplicate Analysis

| File | Exact duplicate rows | Key observations |
|---|---:|---|
| `olist_customers_dataset.csv` | 0 | customer_id is unique; customer_unique_id repeats because customers can place multiple orders. |
| `olist_geolocation_dataset.csv` | 261,831 | Repeated full rows and repeated ZIP prefixes are present; this is a lookup table, not a unique entity table. |
| `olist_order_items_dataset.csv` | 0 | order_id, product_id, and seller_id repeat at item grain; order_item_id is only unique within an order. |
| `olist_order_payments_dataset.csv` | 0 | order_id repeats because an order can have multiple payment records. |
| `olist_order_reviews_dataset.csv` | 0 | review_id and order_id are not globally one-to-one in the raw data. |
| `olist_orders_dataset.csv` | 0 | order_id is unique. |
| `olist_products_dataset.csv` | 0 | product_id is unique. |
| `olist_sellers_dataset.csv` | 0 | seller_id is unique. |
| `product_category_name_translation.csv` | 0 | No exact duplicate rows observed. |

## 5. Missing-Value Analysis

The most important missingness is concentrated in optional review text, operational order timestamps, and product attributes. Missing delivery timestamps can be legitimate for orders that were not delivered; this requires status-aware investigation rather than automatic imputation.

| File | Column | Nulls | Null % | Classification |
|---|---|---:|---:|---|
| `olist_order_reviews_dataset.csv` | `review_comment_title` | 87,656 | 88.34% | Expected/legitimate or investigate |
| `olist_order_reviews_dataset.csv` | `review_comment_message` | 58,247 | 58.70% | Expected/legitimate or investigate |
| `olist_orders_dataset.csv` | `order_approved_at` | 160 | 0.16% | Expected/legitimate or investigate |
| `olist_orders_dataset.csv` | `order_delivered_carrier_date` | 1,783 | 1.79% | Expected/legitimate or investigate |
| `olist_orders_dataset.csv` | `order_delivered_customer_date` | 2,965 | 2.98% | Expected/legitimate or investigate |
| `olist_products_dataset.csv` | `product_category_name` | 610 | 1.85% | Potential data-quality issue |
| `olist_products_dataset.csv` | `product_name_lenght` | 610 | 1.85% | Potential data-quality issue |
| `olist_products_dataset.csv` | `product_description_lenght` | 610 | 1.85% | Potential data-quality issue |
| `olist_products_dataset.csv` | `product_photos_qty` | 610 | 1.85% | Potential data-quality issue |
| `olist_products_dataset.csv` | `product_weight_g` | 2 | 0.01% | Potential data-quality issue |
| `olist_products_dataset.csv` | `product_length_cm` | 2 | 0.01% | Potential data-quality issue |
| `olist_products_dataset.csv` | `product_height_cm` | 2 | 0.01% | Potential data-quality issue |
| `olist_products_dataset.csv` | `product_width_cm` | 2 | 0.01% | Potential data-quality issue |

Missing optional review text is classification C (expected/legitimate missingness). Missing product attributes are classification B (investigate and document). Missing operational order timestamps are classification C when explained by order status, otherwise B.

## 6. Date Analysis

| File | Date column | Minimum | Maximum | Nulls |
|---|---|---|---|---:|
| `orders` | `order_purchase_timestamp` | 2016-09-04 21:15:19 | 2018-10-17 17:30:18 | 0 |
| `orders` | `order_approved_at` | 2016-09-15 12:16:38 | 2018-09-03 17:40:06 | 160 |
| `orders` | `order_delivered_carrier_date` | 2016-10-08 10:34:01 | 2018-09-11 19:48:28 | 1,783 |
| `orders` | `order_delivered_customer_date` | 2016-10-11 13:46:32 | 2018-10-17 13:22:46 | 2,965 |
| `orders` | `order_estimated_delivery_date` | 2016-09-30 00:00:00 | 2018-11-12 00:00:00 | 0 |
| `order_items` | `shipping_limit_date` | 2016-09-19 00:15:34 | 2020-04-09 22:35:08 | 0 |
| `reviews` | `review_creation_date` | 2016-10-02 00:00:00 | 2018-08-31 00:00:00 | 0 |
| `reviews` | `review_answer_timestamp` | 2016-10-07 18:32:28 | 2018-10-29 12:27:35 | 0 |

### Order timestamp sequence checks

| Earlier field | Later field | Comparable rows | Later < earlier |
|---|---|---:|---:|
| `order_purchase_timestamp` | `order_approved_at` | 99,281 | 0 |
| `order_approved_at` | `order_delivered_carrier_date` | 97,644 | 1,359 |
| `order_delivered_carrier_date` | `order_delivered_customer_date` | 96,475 | 23 |
| `order_purchase_timestamp` | `order_delivered_customer_date` | 96,476 | 0 |
| `order_purchase_timestamp` | `order_estimated_delivery_date` | 99,441 | 0 |

A later timestamp occurring before its earlier counterpart is treated as a potential issue requiring investigation; blank operational timestamps can be legitimate for cancelled or incomplete orders.

## 7. Numeric Analysis

Minimum and maximum values are calculated from the raw values. No outliers were removed.

| File | Column | Minimum | Maximum |
|---|---|---:|---:|
| `olist_order_items_dataset.csv` | `order_item_id` | 1 | 21 |
| `olist_order_items_dataset.csv` | `price` | 0.85 | 6735.0 |
| `olist_order_items_dataset.csv` | `freight_value` | 0.0 | 409.68 |
| `olist_order_payments_dataset.csv` | `payment_sequential` | 1 | 29 |
| `olist_order_payments_dataset.csv` | `payment_installments` | 0 | 24 |
| `olist_order_payments_dataset.csv` | `payment_value` | 0.0 | 13664.08 |
| `olist_order_reviews_dataset.csv` | `review_score` | 1 | 5 |
| `olist_products_dataset.csv` | `product_name_lenght` | 5.0 | 76.0 |
| `olist_products_dataset.csv` | `product_description_lenght` | 4.0 | 3992.0 |
| `olist_products_dataset.csv` | `product_photos_qty` | 1.0 | 20.0 |
| `olist_products_dataset.csv` | `product_weight_g` | 0.0 | 40425.0 |
| `olist_products_dataset.csv` | `product_length_cm` | 7.0 | 105.0 |
| `olist_products_dataset.csv` | `product_height_cm` | 2.0 | 105.0 |
| `olist_products_dataset.csv` | `product_width_cm` | 6.0 | 118.0 |
| `olist_customers_dataset.csv` | `customer_zip_code_prefix` | 1003 | 99990 |
| `olist_geolocation_dataset.csv` | `geolocation_zip_code_prefix` | 1001 | 99990 |
| `olist_geolocation_dataset.csv` | `geolocation_lat` | -36.6053744107061 | 45.06593318269697 |
| `olist_geolocation_dataset.csv` | `geolocation_lng` | -101.46676644931476 | 121.10539381057764 |
| `olist_sellers_dataset.csv` | `seller_zip_code_prefix` | 1001 | 99730 |

## 8. Categorical Analysis

Top observed values are shown for orientation; labels were not standardized.

| File | Column | Unique values | Most common values |
|---|---|---:|---|
| `olist_orders_dataset.csv` | `order_status` | 8 | delivered (96,478); shipped (1,107); canceled (625); unavailable (609); invoiced (314); processing (301); created (5); approved (2) |
| `olist_order_payments_dataset.csv` | `payment_type` | 5 | credit_card (76,795); boleto (19,784); voucher (5,775); debit_card (1,529); not_defined (3) |
| `olist_order_reviews_dataset.csv` | `review_score` | 5 | 5 (57,328); 4 (19,142); 1 (11,424); 3 (8,179); 2 (3,151) |
| `olist_sellers_dataset.csv` | `seller_state` | 23 | SP (1,849); PR (349); MG (244); SC (190); RJ (171); RS (129); GO (40); DF (30) |
| `olist_customers_dataset.csv` | `customer_state` | 27 | SP (41,746); RJ (12,852); MG (11,635); RS (5,466); PR (5,045); SC (3,637); BA (3,380); DF (2,140) |
| `olist_products_dataset.csv` | `product_category_name` | 73 | cama_mesa_banho (3,029); esporte_lazer (2,867); moveis_decoracao (2,657); beleza_saude (2,444); utilidades_domesticas (2,335); automotivo (1,900); informatica_acessorios (1,639); brinquedos (1,411) |

## 9. Referential Integrity

Checks compare distinct non-null child values with distinct parent values. They do not alter the source data.

| Relationship | Child distinct values | Unmatched child values | Result |
|---|---:|---:|---|
| `orders.customer_id → customers.customer_id` | 99,441 | 0 | Pass |
| `order_items.order_id → orders.order_id` | 98,666 | 0 | Pass |
| `order_items.product_id → products.product_id` | 32,951 | 0 | Pass |
| `order_items.seller_id → sellers.seller_id` | 3,095 | 0 | Pass |
| `payments.order_id → orders.order_id` | 99,440 | 0 | Pass |
| `reviews.order_id → orders.order_id` | 98,673 | 0 | Pass |
| `products.category → category translation` | 73 | 2 | Investigate |
| `olist_customers_dataset.csv.customer_zip_code_prefix → geolocation.geolocation_zip_code_prefix` | 14,994 | 157 | Investigate |
| `olist_sellers_dataset.csv.seller_zip_code_prefix → geolocation.geolocation_zip_code_prefix` | 2,246 | 7 | Investigate |

The geolocation table has multiple rows per ZIP prefix, so it is a lookup source rather than a one-row-per-prefix parent table.

## 10. Potential Data Quality Issues

| Issue | Table | Column(s) | Evidence | Severity | Recommended Action |
|---|---|---|---|---|---|
| Sparse optional review text | Reviews | `review_comment_title`, `review_comment_message` | 87,658 and 58,274 nulls respectively | Low | Preserve nulls; treat text analysis as optional. |
| Missing operational timestamps | Orders | approval and delivery timestamp fields | 160–2,965 nulls depending on field | Medium | Compare with `order_status`; do not impute blindly. |
| Missing product attributes/categories | Products | category and physical/product-description fields | 610 rows missing category-related fields; 2 rows missing physical fields | Medium | Decide documented unknown-category handling and validate numeric fields. |
| Repeated geolocation rows | Geolocation | all columns / ZIP prefix | 261,831 exact duplicate rows; ZIP prefix is non-unique | Medium | Define a deterministic lookup or aggregate strategy before joining. |
| Repeated customer business entity | Customers | `customer_unique_id` | 96,096 unique values for 99,441 rows | Low | Use the correct customer grain for repeat-customer analysis. |
| Multi-row transaction tables | Items, payments, reviews | `order_id` | One order can have multiple items, payments, or reviews | High | Aggregate each child table at the intended grain before combining measures. |
| Category-language mismatch | Products / translation | `product_category_name` | Product categories are Portuguese; translation is separate | Low | Join the translation lookup and document unmatched values. |
| Potential timestamp sequence violations | Orders | order timestamp fields | The generated date table reports comparable rows and violations | Medium | Investigate status and timezone/source semantics before changing values. |

Severity distinguishes investigation priority, not proven error status. No potential issue was automatically corrected.

## 11. Dataset Limitations

The raw dataset has no direct product cost, profit, discount, customer demographic information, or physical store ID. The project must not invent these fields or claim analyses that require them. Supported topics include revenue, orders, average order value, customer and repeat-customer behavior, product/category performance, seller performance, delivery performance and delays, freight/revenue, payment methods, review scores, geography, and time trends.

## 12. Cleaning Recommendations

1. Preserve raw files and create cleaned outputs separately.
2. Parse date columns explicitly and retain nulls with status-aware meanings.
3. Confirm grains and use composite keys such as (`order_id`, `order_item_id`) for order items.
4. Aggregate items, payments, and reviews before combining order-level measures.
5. Profile and document missing product fields; do not silently replace them.
6. Create a documented geolocation lookup strategy because ZIP prefixes are repeated.
7. Join category translations without overwriting the original Portuguese field.
8. Run foreign-key checks again after cleaning, while retaining an audit of excluded or unmatched records.

### Classification guide

- **A — Definitely a data-quality problem:** violates a confirmed rule, such as a duplicate value in a declared unique key.
- **B — Potential issue requiring investigation:** suspicious or incomplete data whose meaning depends on business context.
- **C — Expected/legitimate behavior:** valid absence or repetition caused by the table grain or business process.

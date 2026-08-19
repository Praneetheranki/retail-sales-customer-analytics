# Data Validation After Cleaning

Validation compares source-shaped raw files with cleaned files. Raw files were read-only inputs.

## Row counts

| File | Raw rows | Cleaned rows | Difference |
|---|---:|---:|---:|
| `olist_customers_dataset.csv` | 99,441 | 99,441 | 0 |
| `olist_geolocation_dataset.csv` | 1,000,163 | 1,000,163 | 0 |
| `olist_order_items_dataset.csv` | 112,650 | 112,650 | 0 |
| `olist_order_payments_dataset.csv` | 103,886 | 103,886 | 0 |
| `olist_order_reviews_dataset.csv` | 99,224 | 99,224 | 0 |
| `olist_orders_dataset.csv` | 99,441 | 99,441 | 0 |
| `olist_products_dataset.csv` | 32,951 | 32,951 | 0 |
| `olist_sellers_dataset.csv` | 3,095 | 3,095 | 0 |
| `product_category_name_translation.csv` | 71 | 71 | 0 |

## Key and duplicate checks

| File | Key/check | Result |
|---|---|---|
| `olist_orders_dataset.csv` | order_id unique | Pass |
| `olist_customers_dataset.csv` | customer_id unique | Pass |
| `olist_products_dataset.csv` | product_id unique | Pass |
| `olist_sellers_dataset.csv` | seller_id unique | Pass |
| `olist_customers_dataset.csv` | Exact duplicate rows | 0 |
| `olist_geolocation_dataset.csv` | Exact duplicate rows | 261,831 |
| `olist_order_items_dataset.csv` | Exact duplicate rows | 0 |
| `olist_order_payments_dataset.csv` | Exact duplicate rows | 0 |
| `olist_order_reviews_dataset.csv` | Exact duplicate rows | 0 |
| `olist_orders_dataset.csv` | Exact duplicate rows | 0 |
| `olist_products_dataset.csv` | Exact duplicate rows | 0 |
| `olist_sellers_dataset.csv` | Exact duplicate rows | 0 |
| `product_category_name_translation.csv` | Exact duplicate rows | 0 |

## Referential integrity

| Relationship | Unmatched values | Result |
|---|---:|---|
| `orders.customer_id → customers.customer_id` | 0 | Pass |
| `order_items.order_id → orders.order_id` | 0 | Pass |
| `order_items.product_id → products.product_id` | 0 | Pass |
| `order_items.seller_id → sellers.seller_id` | 0 | Pass |
| `payments.order_id → orders.order_id` | 0 | Pass |
| `reviews.order_id → orders.order_id` | 0 | Pass |
| `products.category → translation` | 2 | Investigate |
| `olist_customers_dataset.csv.customer_zip_code_prefix → geolocation lookup` | 157 | Investigate |
| `olist_sellers_dataset.csv.seller_zip_code_prefix → geolocation lookup` | 7 | Investigate |

## Remaining nulls

Nulls remain in optional review text, product attributes, and operational order timestamps. No null was filled with an invented value.

## Numeric and date validation

Negative price/freight/payment values: 0; invalid review scores: 0; negative installments: 0; negative product measurements: 0.

Timestamp sequence flags retained: 1,382.

## Category and ZIP coverage

Untranslated product rows: 13; unmatched customer ZIP prefixes: 157; unmatched seller ZIP prefixes: 7.

## Conclusion

Cleaned files are structurally consistent for the next phase, but remaining missingness, source timestamp reversals, untranslated categories, and unmatched ZIP prefixes require explicit handling in SQL/modeling. No claim of perfect cleanliness is made.

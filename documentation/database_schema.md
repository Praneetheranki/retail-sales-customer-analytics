# MySQL Database Schema

## 1. Database overview

Database name: `retail_sales_analytics`

The design keeps the cleaned Olist data relational. It does not create a physical-store table or unsupported cost, profit, discount, or demographic columns. The database `geolocation` table uses the processed one-row-per-ZIP lookup rather than the 1,000,163-row observation file, while the source-shaped cleaned geolocation CSV remains available outside MySQL.

## 2. Tables and grain

| Table | Rows loaded from | Grain |
|---|---:|---|
| `customers` | 99,441 | One Olist customer record associated with an order. |
| `orders` | 99,441 | One order. |
| `order_items` | 112,650 | One product line within an order; an order can have multiple lines. |
| `products` | 32,951 | One product. |
| `sellers` | 3,095 | One seller. |
| `payments` | 103,886 | One payment record; an order can have multiple records. |
| `reviews` | 99,224 | One review record. `review_id` repeats in the source, so the table uses a technical record key. |
| `geolocation` | 19,015 | One deterministic ZIP-prefix lookup row. |
| `product_category_translation` | 71 | One Portuguese-to-English category mapping. |

## 3. Primary keys

| Table | Primary key | Reason |
|---|---|---|
| `customers` | `customer_id` | Validated unique in cleaned data. |
| `orders` | `order_id` | Validated unique. |
| `order_items` | (`order_id`, `order_item_id`) | `order_item_id` repeats across orders and is only an order-local sequence. |
| `products` | `product_id` | Validated unique. |
| `sellers` | `seller_id` | Validated unique. |
| `payments` | (`order_id`, `payment_sequential`) | Payment sequence is order-local; the pair represents a payment record. |
| `reviews` | `review_record_id` | Technical auto-increment key required because source `review_id` repeats. Source `review_id` is retained and indexed. |
| `geolocation` | `geolocation_zip_code_prefix` | The processed lookup has one row per ZIP prefix. |
| `product_category_translation` | `product_category_name` | One translation row per Portuguese category in the supplied mapping. |

## 4. Foreign keys and relationships

```text
customers (1) ────────< orders (many)
                         |
                         ├────< order_items >──── products
                         |          |
                         |          └─────────── sellers
                         |
                         ├────< payments
                         └────< reviews

products.product_category_name ── lookup ──> product_category_translation
customers.customer_zip_code_prefix ────────> geolocation lookup (non-FK)
sellers.seller_zip_code_prefix ────────────> geolocation lookup (non-FK)
```

Implemented foreign keys:

- `orders.customer_id` → `customers.customer_id`
- `order_items.order_id` → `orders.order_id`
- `order_items.product_id` → `products.product_id`
- `order_items.seller_id` → `sellers.seller_id`
- `payments.order_id` → `orders.order_id`
- `reviews.order_id` → `orders.order_id`

Category and ZIP relationships are lookup joins rather than enforced foreign keys. Profiling found two untranslated product categories, 157 unmatched customer ZIP prefixes, and 7 unmatched seller ZIP prefixes. Enforcing those as foreign keys would reject retained source records.

## 5. Important columns and data types

| Table | Important columns | MySQL types / rationale |
|---|---|---|
| `customers` | IDs, ZIP, city, state | `VARCHAR(32)` IDs; `VARCHAR(5)` ZIP; text city; `CHAR(2)` state. |
| `orders` | order/customer IDs, status, timestamps, issue flag | IDs as `VARCHAR(32)`; timestamps as nullable/required `DATETIME`; status and audit flag as `VARCHAR`. |
| `order_items` | product/seller IDs, price, freight | IDs as `VARCHAR(32)`; amounts as `DECIMAL(12,2)`; order-local sequence as unsigned integer. |
| `products` | category, dimensions, weight | Category as nullable text; measures as nullable numeric `DECIMAL`/unsigned small integers. |
| `sellers` | seller ID, ZIP, city, state | String IDs and ZIP; state `CHAR(2)`. |
| `payments` | type, installments, value | Type text; counts as unsigned small integers; value `DECIMAL(12,2)`. |
| `reviews` | source review ID, score, text, dates | Source ID indexed but not unique; score `TINYINT`; text `TEXT`; dates `DATETIME`. |
| `geolocation` | ZIP, latitude, longitude, city, state | ZIP primary key; coordinates `DECIMAL(10,7)`; text location fields. |

Prices, freight, and payments use `DECIMAL` to avoid floating-point currency behavior. Optional source dates, product attributes, and review text remain nullable.

## 6. Indexes

Indexes support common joins and filtering:

- Customer unique ID, customer ZIP, customer state
- Order customer ID, purchase timestamp, status
- Order-item product ID, seller ID, shipping-limit date
- Product Portuguese and English category
- Seller ZIP and state
- Payment type
- Review source ID and order ID
- Geolocation state and ZIP primary key
- Category translation English label

No indexes were added for unsupported business fields such as cost, profit, discount, or store ID.

## 7. Design decisions

1. Source-shaped relational tables are preserved rather than creating one giant denormalized table.
2. Reviews use a surrogate technical key only because the observed source `review_id` is not unique.
3. The processed geolocation lookup is loaded because it gives deterministic one-row-per-ZIP joins; the source observation file remains outside the database load.
4. Missing values are loaded as `NULL`, not fabricated defaults.
5. Timestamp reversals are retained and exposed through `timestamp_sequence_issue` for investigation.
6. No FK is enforced on category or ZIP lookups where source unmatched values were documented.

## 8. Known limitations

- Olist does not provide product cost, profit, discount, customer demographics, or physical store ID.
- The geolocation table is an aggregated lookup, so it does not preserve every source observation inside MySQL.
- Review text is highly sparse.
- Some operational timestamps are missing or have source sequence reversals.
- Two product categories have no supplied English translation.
- ZIP-prefix coverage is incomplete for some customer and seller records.


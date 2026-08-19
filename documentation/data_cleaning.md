# Data Cleaning

## 1. Cleaning Strategy

Raw CSVs remain immutable. Cleaning produces separate relational CSVs in `data/cleaned/`; a deterministic ZIP-prefix helper is written to `data/processed/`. No fake cost, profit, discount, demographic, or store fields were created.

## 2. Table Grain

| Table | Grain and treatment |
|---|---|
| Orders | One row per order; all 99,441 rows retained. |
| Order items | One row per order-product line; (`order_id`, `order_item_id`) retained as the candidate line key. |
| Payments | One row per payment record; repeated `order_id` values retained. |
| Reviews | One row per review record; repeated `review_id`/`order_id` observations retained. |
| Customers | One order-specific customer row; `customer_unique_id` retained for repeat-customer analysis. |
| Products | One row per product; `product_id` retained as the key. |
| Sellers | One row per seller; `seller_id` retained as the key. |
| Geolocation | One observation per source row in cleaned data; a separate one-row-per-ZIP lookup is provided. |
| Category translation | One Portuguese-to-English mapping row. |

## 3. Data Type Corrections

- Parsed 0 non-null date values that failed conversion (expected 0); all relevant date columns are written as ISO datetime text in cleaned CSVs.
- Converted ZIP prefixes in customers, sellers, and geolocation to five-character text keys; 270,755 cell representations changed (numeric key meaning preserved).
- Trimmed leading/trailing formatting whitespace in 11,450 text cells; nulls were preserved.
- Numeric values were parsed without rounding or outlier removal.

## 4. Missing Values

- Review title/message nulls were retained; no text was fabricated.
- Missing product category and physical attributes were retained.
- Missing order approval/delivery timestamps were retained and not imputed; their interpretation depends on `order_status`.

## 5. Duplicate Handling

- No rows were removed from any cleaned relational table (0 total removals).
- The 261,831 exact duplicate geolocation rows were retained in the cleaned source-shaped geolocation file because the raw table represents observations, not a declared unique ZIP key.
- A separate lookup consolidates geolocation from 1,000,163 rows to 19,015 ZIP prefixes. It uses median latitude/longitude and deterministic alphabetically-first mode selection for city/state ties.

## 6. Timestamp Validation

- Approval after carrier-handoff sequence reversals: 1,359; 1350 are delivered and 9 are shipped.
- Carrier-handoff after customer-delivery reversals: 23; all are delivered.
- These rows were retained and flagged in cleaned orders with `timestamp_sequence_issue`; timestamps were not rewritten because the source context does not prove which value is wrong.

## 7. Numeric Validation

- Negative price: 0; negative freight: 0; negative payment value: 0.
- Review scores outside 1–5: 0; negative payment installments: 0.
- Negative product dimensions/weight: 0.
- No numeric records were removed. Two zero-installment payments were retained as source values and require business-context review.

## 8. Category Translation

- Added `product_category_name_english` to cleaned products using the supplied translation table; 32,328 product rows received a mapping.
- 13 product rows retain a missing English translation because their source categories (`pc_gamer` and `portateis_cozinha_e_preparadores_de_alimentos`) are not in the translation file. The original Portuguese field was preserved.

## 9. Geolocation Handling

- Cleaned geolocation preserves all 1,000,163 source rows. The processed lookup contains one row per ZIP prefix (19,015).
- Customer ZIP prefixes unmatched to the lookup: 157; seller ZIP prefixes unmatched: 7. No coordinates were fabricated and unmatched entities were retained.

## 10. Referential Integrity

| Relationship | Child distinct values | Unmatched after cleaning |
|---|---:|---:|
| `orders.customer_id → customers.customer_id` | 99,441 | 0 |
| `order_items.order_id → orders.order_id` | 98,666 | 0 |
| `order_items.product_id → products.product_id` | 32,951 | 0 |
| `order_items.seller_id → sellers.seller_id` | 3,095 | 0 |
| `payments.order_id → orders.order_id` | 99,440 | 0 |
| `reviews.order_id → orders.order_id` | 98,673 | 0 |
| `products.category → translation` | 73 | 2 |
| `olist_customers_dataset.csv.customer_zip_code_prefix → geolocation lookup` | 14,994 | 157 |
| `olist_sellers_dataset.csv.seller_zip_code_prefix → geolocation lookup` | 2,246 | 7 |

All transactional foreign-key checks are complete after cleaning. Category and ZIP lookup exceptions remain documented rather than silently dropped.

## 11. Records Removed

No records were removed from cleaned relational outputs. The geolocation lookup is a derived aggregation, not a deletion or replacement of the cleaned source-shaped table.

## 12. Records Retained Despite Issues

Rows with missing optional review text, missing product attributes, missing operational dates, repeated business keys caused by table grain, zero installments, and timestamp sequence reversals were retained. These conditions are documented for downstream analysis.

## 13. Derived/Processed Datasets

- `data/processed/olist_geolocation_lookup.csv`: one row per ZIP prefix, median coordinates, deterministic mode city/state.

## 14. Final Validation

- Cleaned outputs created: 9; raw input files analyzed: 9.
- Primary-key and foreign-key checks are recorded in `documentation/data_validation_after_cleaning.md`.
- Remaining nulls and known exceptions are intentional and documented; the data is not claimed to be perfect.

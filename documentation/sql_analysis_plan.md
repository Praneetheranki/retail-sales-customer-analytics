# Phase 5 SQL Analysis Plan

## 1. Phase 5 Objective

Phase 5 uses read-only SQL analysis to answer business questions from the validated MySQL database `retail_sales_analytics`.

The goal is to produce clear, reusable queries for later Power BI reporting while preserving the validated Phase 1-4 work. No raw data, cleaned CSV files, database schema, table definitions, or cleaning logic are changed in this phase.

Execution status: **Executed successfully in the user's authenticated local MySQL session.**

## 2. Business Objectives

- Measure overall sales, order, payment, and customer performance.
- Analyze monthly and yearly order/payment trends.
- Identify high-performing product categories, products, and sellers.
- Understand customer repeat-purchase behavior.
- Analyze customer geography using supported customer city/state fields.
- Review payment method and installment behavior.
- Measure customer satisfaction through review scores.
- Evaluate delivery performance and late-delivery patterns.
- Prepare SQL outputs that can later support Power BI visuals.

## 3. Business Questions

The approved Phase 5 SQL file implements these questions:

1. What are total orders, total payment value, average order value, and active customers?
2. How do orders and payment value trend by month and year?
3. Which product categories generate the highest item revenue and order volume?
4. Which sellers contribute the most item revenue and orders?
5. What percentage of customers are repeat purchasers?
6. Which states/cities have the highest customer order volume?
7. Which payment methods are most used and highest value?
8. How common are installment payments?
9. What is the review score distribution and average review score?
10. Which categories have high sales but lower review scores?
11. How often are orders delivered late versus estimated delivery date?
12. Does late delivery correlate with lower review scores?
13. Which sellers have high order volume but lower review performance?
14. Which order statuses are most common?
15. Which months show peak demand?

## 4. Tables Used

| Table | Analysis use |
|---|---|
| `customers` | Customer records, unique customer IDs, customer city/state, ZIP prefixes |
| `orders` | Order count, order status, purchase dates, delivery dates |
| `order_items` | Product/category/seller item revenue, freight, item-level analysis |
| `products` | Product category and product attributes |
| `sellers` | Seller location and seller-level performance |
| `payments` | Payment value, payment method, installment behavior |
| `reviews` | Review score and customer satisfaction analysis |
| `geolocation` | ZIP-prefix lookup coverage and later geographic enrichment |
| `product_category_translation` | Category translation reference |

## 5. Important Relationships

| Relationship | Usage |
|---|---|
| `customers.customer_id` -> `orders.customer_id` | Customer order analysis |
| `orders.order_id` -> `order_items.order_id` | Item, product, category, and seller analysis |
| `products.product_id` -> `order_items.product_id` | Product/category analysis |
| `sellers.seller_id` -> `order_items.seller_id` | Seller analysis |
| `orders.order_id` -> `payments.order_id` | Payment and order-value analysis |
| `orders.order_id` -> `reviews.order_id` | Review and delivery satisfaction analysis |
| `products.product_category_name` -> `product_category_translation.product_category_name` | Category label reference |
| customer/seller ZIP prefixes -> `geolocation.geolocation_zip_code_prefix` | Geographic lookup where matched |

The ZIP and category relationships are not enforced as strict foreign keys because Phase 4 documented unmatched ZIP prefixes and untranslated product categories.

## 6. Metric Definitions

| Metric | Definition |
|---|---|
| Total orders | `COUNT(DISTINCT orders.order_id)` |
| Unique customers | `COUNT(DISTINCT customers.customer_unique_id)` |
| Payment value / order revenue | `SUM(payments.payment_value)`, pre-aggregated to `order_id` when joined to orders |
| Average order value | Average of order-level summed `payment_value` |
| Item revenue | `SUM(order_items.price)` |
| Freight value | `SUM(order_items.freight_value)` |
| Item lines | `COUNT(*)` from `order_items` |
| Seller orders | `COUNT(DISTINCT order_items.order_id)` by seller |
| Repeat customer | A `customer_unique_id` with more than one distinct order |
| Review score | `reviews.review_score`, valid range 1-5 |
| Late order | Delivered order where `order_delivered_customer_date > order_estimated_delivery_date` |
| Delivery days | `DATEDIFF(order_delivered_customer_date, order_purchase_timestamp)` |

## 7. Grain Considerations

The database contains several one-to-many relationships. Phase 5 queries must control grain before aggregating.

Important grain rules:

- Payments are aggregated to `order_id` before joining to `orders`, `customers`, or `reviews`.
- Product/category/seller performance uses `order_items.price` as item revenue, not `payments.payment_value`.
- Review analysis uses order-level review averages when joining reviews to product/category/seller analysis.
- Order-category and order-seller combinations are deduplicated before joining review scores.
- `COUNT(DISTINCT order_id)` is used where order count is required.
- Multiple payment rows, review rows, and item rows are treated as valid one-to-many source behavior.

## 8. SQL Techniques Used

The Phase 5 SQL file demonstrates:

- Explicit `JOIN` and `LEFT JOIN`
- `GROUP BY`
- `COUNT` and `COUNT(DISTINCT ...)`
- `SUM`, `AVG`, `MIN`, and `MAX`
- `CASE` expressions
- `YEAR()`, `MONTH()`, and `DATE_FORMAT()`
- Common table expressions (CTEs)
- Window functions such as `RANK()`
- `HAVING` filters for minimum-volume analysis
- `COALESCE` and `NULLIF` for intentional null handling
- Readable aliases and comments explaining grain decisions

## 9. Power BI-Useful Outputs

The queries in `sql/05_sql_analysis.sql` can later support these Power BI tables or visuals:

| Output | Possible Power BI use |
|---|---|
| Overall KPI summary | KPI cards |
| Monthly orders/payment trend | Line chart |
| Monthly peak demand ranking | Top months table |
| Category performance | Bar chart / matrix |
| Product revenue ranking | Top products table |
| Seller performance ranking | Seller leaderboard |
| Repeat-customer summary | Customer behavior KPI |
| Customer state/city orders | Map or geographic bar chart |
| Payment method summary | Donut/bar chart |
| Installment distribution | Column chart |
| Review score distribution | Bar chart |
| Category review performance | Sales vs satisfaction matrix |
| Delivery performance summary | On-time vs late KPI |
| Late delivery vs review score | Comparison visual |
| Order status distribution | Status breakdown chart |

## 10. Phase 5 Execution Results

The Phase 5 SQL file executed successfully in MySQL. The results below are documented from the latest completed MySQL output shared by the user.

### Overall Business Performance

| Metric | Result |
|---|---:|
| Total orders | 99,441 |
| Unique customers | 96,096 |
| Total payment value | 16,008,872.12 |
| Average order value | 160.99 |

Interpretation: The project now has validated order-level payment KPIs. `payment_value` is used as the payment/order value measure and is handled at order grain where needed to avoid multiplying payment rows.

### Customer Repeat Behavior

| Metric | Result |
|---|---:|
| Unique customers | 96,096 |
| One-time customers | 93,099 |
| Repeat customers | 2,997 |
| Repeat-customer percentage | 3.12% |

Interpretation: Repeat purchasing is relatively low in this dataset. The repeat-customer calculation is based on `customer_unique_id` and distinct orders, not the order-specific `customer_id`.

### Review Distribution

| Review score | Review count |
|---:|---:|
| 1 | 11,424 |
| 2 | 3,151 |
| 3 | 8,179 |
| 4 | 19,142 |
| 5 | 57,328 |

| Metric | Result |
|---|---:|
| Total reviews | 99,224 |
| Average review score | 4.09 |

Validation note: The review-score counts sum to 99,224, matching the final repaired `reviews` table count.

### Delivery Performance

| Metric | Result |
|---|---:|
| Delivered orders with delivery date | 96,470 |
| On-time or early orders | 88,644 |
| Late orders | 7,826 |
| Late-delivery percentage | 8.11% |

Interpretation: Late delivery is defined as `order_delivered_customer_date > order_estimated_delivery_date`. Orders with missing customer delivery dates are excluded from this delivered-order delivery KPI.

The Phase 5 late-order count differs by one from the Phase 4 `delivered_after_estimated_date` quality-check count because the checks use different analytical contexts/filters. Phase 5 restricts the KPI to delivered orders with a non-null customer delivery date for dashboard-ready delivery analysis. Phase 4 remains unchanged.

### Delivery vs Review Association

| Delivery timing group | Average review score |
|---|---:|
| On-time or early | 4.29 |
| Late | 2.57 |

Interpretation: Late deliveries are associated with substantially lower average review scores. This should be described as an association, not proof that late delivery caused the lower scores.

### Phase 4 Anomalies Carried Into Analysis

| Check | Result | Interpretation |
|---|---:|---|
| Zero payment installments | 2 | Source-data anomaly retained |
| Untranslated categories | 2 categories / 13 product rows | Translation coverage limitation |
| Unmatched customer ZIP prefixes | 157 | Geolocation lookup coverage limitation |
| Unmatched seller ZIP prefixes | 7 | Geolocation lookup coverage limitation |
| Carrier before approval | 1,359 | Source timestamp anomaly |
| Delivery before carrier | 23 | Source timestamp anomaly |
| Review creation before purchase | 74 | Review timeline anomaly |
| Review answer before purchase | 63 | Review timeline anomaly |
| Payment total mismatch orders | 304 | Requires careful interpretation |
| Orders without items | 775 | Source/order-status characteristic |
| Orders without payments | 1 | Source-data anomaly retained |
| Orders without reviews | 768 | Review coverage limitation |
| Delivered after estimated date | 7,827 | Late-delivery quality-check count |
| Payment sequence gaps/duplicates | 80 | Requires business interpretation |

These findings were not automatically corrected because doing so would require unsupported assumptions.

### Detailed Ranking Outputs

The SQL file includes executed queries for top product categories, top products, top sellers, customer geography, payment behavior, category satisfaction, seller satisfaction, order status, and peak-demand months.

Detailed ranking values are not repeated here because the current workspace does not contain a saved MySQL output file, and only the headline result values above were available in the continuation prompt. These result tables should be added later only from the actual MySQL output, not from estimates or memory.

## 11. Validation Notes

### Grain Validation

| Area | Validation result |
|---|---|
| Overall KPIs | Payments are pre-aggregated to `order_id` before joining to orders/customers. |
| Monthly trends | Uses `order_purchase_timestamp`; payment value is pre-aggregated to order grain. |
| Product/category performance | Uses `order_items.price` as item revenue and `COUNT(DISTINCT order_id)` for order volume. |
| Seller performance | Uses `order_items.price`; seller order counts use distinct orders. |
| Customer analysis | Repeat behavior uses `customer_unique_id` and distinct orders. |
| Payment analysis | Separates payment records from orders containing each payment type. |
| Review analysis | Review score distribution uses review-level grain. |
| Category/seller satisfaction | Reviews are averaged at order grain before category/seller joins to reduce row multiplication risk. |
| Delivery analysis | Uses order-level delivery timestamps and filters intentionally for delivered orders where required. |

No critical grain or double-counting issue was identified in the implemented SQL.

### Time-Series Limitation

Monthly analysis uses `orders.order_purchase_timestamp`. The dataset contains partial periods at the beginning and end, especially 2016 and late 2018. These partial months/years should not be compared directly with complete periods without noting the coverage limitation.

### Revenue Definition Validation

The SQL distinguishes:

- `payment_value`: order/payment value from the `payments` table.
- `item_revenue`: item-level revenue from `order_items.price`.
- `freight_value`: freight amount from `order_items.freight_value`.
- `total_orders`: distinct order count.
- `item_lines`: order-item row count.
- `unique_customers`: distinct `customer_unique_id`.

Payment value and item revenue are related but not identical. They should be explained separately in the dashboard and README.

## 12. Business Insights

1. Overall performance: The dataset contains 99,441 orders from 96,096 unique customers, with total payment value of 16,008,872.12 and average order value of 160.99.
2. Customer behavior: Most customers are one-time purchasers. Only 2,997 customers are repeat purchasers, representing 3.12% of unique customers.
3. Reviews: The review distribution is strongly positive, with 57,328 five-star reviews and an average review score of 4.09.
4. Delivery performance: 7,826 of 96,470 delivered orders with delivery dates were late, giving a late-delivery percentage of 8.11%.
5. Delivery and satisfaction: Late deliveries are associated with a much lower average review score, 2.57 compared with 4.29 for on-time or early deliveries.
6. Data limitations remain visible in analysis: zero-installment payments, timestamp anomalies, unmatched ZIP prefixes, untranslated categories, and missing item/payment/review coverage are retained and documented rather than forced to zero.
7. Product/category, top-product, top-seller, geographic, payment-method, order-status, and peak-demand insights should be documented from the full MySQL output tables before final GitHub presentation.

## 13. Known Limitations

- The dataset does not contain product cost, profit, discount, customer demographics, or physical store IDs.
- Item revenue and payment value are related but not identical; they should not be casually mixed.
- Some orders have no item, payment, or review records, as documented in Phase 4.
- Some timestamps are anomalous and should be interpreted carefully rather than overwritten.
- Review IDs can repeat in the source; the database uses `review_record_id` as the unique technical key.
- Some product categories do not have English translations.
- Some customer and seller ZIP prefixes do not match the geolocation lookup.
- Detailed top category, top product, top seller, geographic, payment-method, order-status, and peak-month result tables are not yet saved in the repository documentation.
- The current documented numerical findings use only the verified values supplied from the latest MySQL execution output.

## 14. Implementation Status

Created:

- `sql/05_sql_analysis.sql`
- `documentation/sql_analysis_plan.md`

Phase 5 status: **Implemented and executed; detailed result documentation is partially complete.**

To fully close Phase 5 later:

1. Save or share the full MySQL output tables for category, product, seller, geography, payment, order-status, and monthly ranking queries.
2. Add those verified result tables to this documentation.
3. Validate any suspicious ranking or outlier values.
4. Prepare result outputs for later Power BI modeling.

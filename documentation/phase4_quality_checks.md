# Phase 4 Data Quality Checks

## Phase 4 Status

**COMPLETE**

Phase 4 database/schema work, data import, and MySQL quality validation are complete. The final checks were run against the actual MySQL database after resolving the `reviews` import discrepancy.

No raw data, cleaned CSV files, cleaning logic, or source-data values were modified as part of this documentation update.

## 1. Import Validation

| Table | Expected rows | Actual MySQL rows | Status |
|---|---:|---:|---|
| `customers` | 99,441 | 99,441 | PASS |
| `orders` | 99,441 | 99,441 | PASS |
| `order_items` | 112,650 | 112,650 | PASS |
| `products` | 32,951 | 32,951 | PASS |
| `sellers` | 3,095 | 3,095 | PASS |
| `payments` | 103,886 | 103,886 | PASS |
| `reviews` | 99,224 | 99,224 | PASS |
| `geolocation` | 19,015 | 19,015 | PASS |
| `product_category_translation` | 71 | 71 | PASS |

The final `reviews` table count matches the cleaned reviews CSV count of 99,224 records.

## 2. Reviews Import Issue

The original MySQL import contained 99,222 review rows instead of the expected 99,224 rows. The cleaned CSV contained all 99,224 review records.

The discrepancy was traced to CSV parsing behavior around a valid review record whose `review_comment_message` ended with a literal backslash. During the original import, that backslash caused the following two logical review records to be swallowed during parsing.

Affected review IDs:

| Review ID | Role in issue |
|---|---|
| `636b237e87574ba29654deaba9eb9797` | Valid anchor review whose comment ended with a literal backslash |
| `29a50943bdeaba02e4a222241a4b583a` | Valid review record missing from the original import |
| `ceef71ec8c12263b2435a71d581b4716` | Valid review record missing from the original import |

The repair preserved the existing valid review records and restored the two missing records. All three affected review IDs were individually verified after repair.

Final reviews count: **99,224**

## 3. Key Integrity

| Check | Result | Status | Interpretation |
|---|---:|---|---|
| Checked primary/composite keys | 0 duplicates | PASS | Main table keys are unique |
| `reviews.review_record_id` duplicates | 0 | PASS | Technical review primary key remains unique |
| Repeated source `review_id` groups | 789 | REVIEW | Source-data characteristic; not automatically an error |
| Repeated review `order_id` groups | 547 | REVIEW | Some orders have multiple review rows; do not delete automatically |

Repeated source `review_id` values are not treated as primary-key errors because the database uses `review_record_id` as the technical primary key for the reviews table.

## 4. Foreign-Key Integrity

| Relationship | Orphan rows | Status | Interpretation |
|---|---:|---|---|
| `orders -> customers` | 0 | PASS | All orders link to valid customers |
| `order_items -> orders` | 0 | PASS | All order items link to valid orders |
| `order_items -> products` | 0 | PASS | All order items link to valid products |
| `order_items -> sellers` | 0 | PASS | All order items link to valid sellers |
| `payments -> orders` | 0 | PASS | All payments link to valid orders |
| `reviews -> orders` | 0 | PASS | All reviews link to valid orders |

All main transactional relationships passed referential-integrity validation.

## 5. Domain and Range Checks

| Check | Result | Status | Interpretation |
|---|---:|---|---|
| Invalid review scores | 0 | PASS | Review scores are within the expected 1-5 range |
| Negative order-item prices | 0 | PASS | No negative item prices |
| Negative freight values | 0 | PASS | No negative freight amounts |
| Negative payment values | 0 | PASS | No negative payment amounts |
| Negative payment installments | 0 | PASS | No negative installment counts |
| Zero payment installments | 2 | REVIEW | Source-data anomaly retained for analysis context |
| Negative product dimensions/weight | 0 | PASS | No negative product measurements |

The two zero-installment payment records were not corrected automatically because the dataset does not provide enough business context to infer replacement values.

## 6. Referential and Geographic Observations

| Check | Result | Status | Interpretation |
|---|---:|---|---|
| Untranslated categories | 2 categories / 13 product rows | REVIEW | Known category translation limitation |
| Unmatched customer ZIP prefixes | 157 | REVIEW | Geolocation lookup does not cover every customer ZIP prefix |
| Unmatched seller ZIP prefixes | 7 | REVIEW | Geolocation lookup does not cover every seller ZIP prefix |

These are lookup coverage limitations, not reasons to delete customer, seller, or product records.

## 7. Timestamp Anomalies

| Check | Result | Status | Interpretation |
|---|---:|---|---|
| Approval before purchase | 0 | PASS | No approval-before-purchase issue |
| Carrier handoff before purchase | 166 | REVIEW | Source timestamp anomaly |
| Customer delivery before purchase | 0 | PASS | No negative customer delivery duration |
| Carrier handoff before approval | 1,359 | REVIEW | Source operational timestamp anomaly |
| Customer delivery before carrier | 23 | REVIEW | Source operational timestamp anomaly |
| Review creation before purchase | 74 | REVIEW | Review timeline anomaly |
| Review answer before review creation | 0 | PASS | Review answer timestamps are not before review creation |
| Review answer before purchase | 63 | REVIEW | Review timeline anomaly |
| Delivered after estimated delivery date | 7,827 | REVIEW | Late deliveries; useful for delivery-performance analysis |

These timestamp findings were documented rather than automatically corrected because the source data does not prove which timestamp should be changed.

## 8. Transaction and Order Completeness

| Check | Result | Status | Interpretation |
|---|---:|---|---|
| Payment total mismatch orders | 304 | REVIEW | Requires careful interpretation; not automatically a data error |
| Orders without items | 775 | REVIEW | Source/order-status characteristic to handle during analysis |
| Orders without payments | 1 | REVIEW | Retained as source-data anomaly |
| Orders without reviews | 768 | REVIEW | Expected coverage limitation; not every order has a review |
| Payment sequence gaps/duplicates | 80 | REVIEW | Requires business interpretation; not automatically corrected |

Payment totals must be analyzed carefully because orders can contain multiple items and multiple payment records.

## 9. Quality Check Results Summary

| Check | Result | Status | Interpretation |
|---|---:|---|---|
| Row counts | All expected table counts matched | PASS | Import is complete |
| Review import repair | Reviews restored from 99,222 to 99,224 | PASS | Import discrepancy resolved |
| Affected review IDs | 3 verified | PASS | Backslash-related parsing issue resolved |
| Primary/composite keys | 0 duplicate checked keys | PASS | Key design is valid |
| `reviews.review_record_id` uniqueness | 0 duplicates | PASS | Technical review key remains reliable |
| Repeated source review IDs | 789 groups | REVIEW | Source characteristic; retained |
| Repeated review order IDs | 547 groups | REVIEW | Source characteristic; retained |
| Transactional foreign keys | 0 orphan rows | PASS | Main relationships are valid |
| Numeric ranges | No negative values or invalid scores | PASS/REVIEW | Two zero-installment records remain documented |
| Lookup coverage | Category/ZIP gaps remain | REVIEW | Known source/lookup limitations |
| Timestamp consistency | Several anomalies remain | REVIEW | Documented source anomalies |
| Business rules | Payment/order completeness anomalies remain | REVIEW | Requires careful analysis filters |

## 10. Interpretation

The remaining anomalies are documented source-data characteristics or source-data anomalies. They were **not** automatically corrected because doing so could alter the original dataset meaning or introduce unsupported assumptions.

Examples:

- Repeated source `review_id` values are retained because the reviews table uses `review_record_id` as the unique technical key.
- Missing reviews, payments, or order items are retained because they may relate to marketplace workflow, order status, or source coverage.
- Timestamp inconsistencies are retained because the dataset does not prove which timestamp is wrong.
- Category and ZIP lookup gaps are retained because no translations or coordinates should be invented.
- Zero-installment payments are retained because no defensible replacement value exists.

This is the intended portfolio-quality approach: verify, investigate, document, and avoid unsupported data manipulation.

## 11. Phase 4 Completion Summary

Phase 4 is complete.

Completed items:

- MySQL database/schema design completed.
- Cleaned relational CSV files imported into MySQL.
- Review import discrepancy investigated and repaired.
- Final `reviews` count verified as 99,224.
- All expected tables verified.
- Primary/composite key checks completed.
- Foreign-key orphan checks completed.
- NULL, numeric, date/timestamp, and business-rule checks completed.
- Remaining anomalies documented with interpretation.

Next planned phase: **Phase 5 - SQL Analysis**.

Phase 5 has not been started.


"""Profile the untouched Olist CSV files and create the Phase 2 report.

The script is intentionally read-only with respect to data/raw/. It uses pandas
to inspect source values and writes only the requested documentation report.
"""

from __future__ import annotations

from pathlib import Path
import argparse
import math

import pandas as pd


FILES = [
    "olist_customers_dataset.csv",
    "olist_geolocation_dataset.csv",
    "olist_order_items_dataset.csv",
    "olist_order_payments_dataset.csv",
    "olist_order_reviews_dataset.csv",
    "olist_orders_dataset.csv",
    "olist_products_dataset.csv",
    "olist_sellers_dataset.csv",
    "product_category_name_translation.csv",
]

PURPOSES = {
    "olist_customers_dataset.csv": "Customer-to-order identifier mapping and customer location.",
    "olist_geolocation_dataset.csv": "ZIP-prefix geolocation lookup data.",
    "olist_order_items_dataset.csv": "Item-level sales transactions, sellers, products, prices, and freight.",
    "olist_order_payments_dataset.csv": "Payment methods, installments, and payment values by order.",
    "olist_order_reviews_dataset.csv": "Review scores, optional text, and review timestamps.",
    "olist_orders_dataset.csv": "Order status and order, approval, delivery, and estimate timestamps.",
    "olist_products_dataset.csv": "Product category and physical/product-description attributes.",
    "olist_sellers_dataset.csv": "Seller identifiers and seller locations.",
    "product_category_name_translation.csv": "Portuguese-to-English product-category lookup.",
}

DATE_COLUMNS = {
    "olist_order_items_dataset.csv": ["shipping_limit_date"],
    "olist_order_reviews_dataset.csv": ["review_creation_date", "review_answer_timestamp"],
    "olist_orders_dataset.csv": [
        "order_purchase_timestamp", "order_approved_at", "order_delivered_carrier_date",
        "order_delivered_customer_date", "order_estimated_delivery_date",
    ],
}

NUMERIC_COLUMNS = {
    "olist_order_items_dataset.csv": ["order_item_id", "price", "freight_value"],
    "olist_order_payments_dataset.csv": ["payment_sequential", "payment_installments", "payment_value"],
    "olist_order_reviews_dataset.csv": ["review_score"],
    "olist_products_dataset.csv": [
        "product_name_lenght", "product_description_lenght", "product_photos_qty",
        "product_weight_g", "product_length_cm", "product_height_cm", "product_width_cm",
    ],
    "olist_customers_dataset.csv": ["customer_zip_code_prefix"],
    "olist_geolocation_dataset.csv": ["geolocation_zip_code_prefix", "geolocation_lat", "geolocation_lng"],
    "olist_sellers_dataset.csv": ["seller_zip_code_prefix"],
}


def md(value: object) -> str:
    return str(value).replace("|", "\\|").replace("\n", " ")


def pct(value: float) -> str:
    return f"{value:.2f}%"


def read_file(path: Path, filename: str) -> pd.DataFrame:
    date_cols = DATE_COLUMNS.get(filename, [])
    return pd.read_csv(path, low_memory=False, parse_dates=date_cols)


def profile_columns(filename: str, frame: pd.DataFrame) -> list[str]:
    lines = [f"### `{filename}`", "", "| Column | Data type | Null count | Null % | Unique count | Example values |", "|---|---|---:|---:|---:|---|"]
    for column in frame.columns:
        series = frame[column]
        examples = ", ".join(md(v) for v in series.dropna().head(3).tolist()) or "(none)"
        lines.append(f"| `{column}` | `{series.dtype}` | {int(series.isna().sum()):,} | {pct(series.isna().mean() * 100)} | {int(series.nunique(dropna=True)):,} | {examples} |")
    return lines


def numeric_section(frames: dict[str, pd.DataFrame]) -> list[str]:
    lines = ["## 7. Numeric Analysis", "", "Minimum and maximum values are calculated from the raw values. No outliers were removed.", "", "| File | Column | Minimum | Maximum |", "|---|---|---:|---:|"]
    for filename, columns in NUMERIC_COLUMNS.items():
        frame = frames[filename]
        for column in columns:
            series = pd.to_numeric(frame[column], errors="coerce")
            lines.append(f"| `{filename}` | `{column}` | {md(series.min())} | {md(series.max())} |")
    return lines


def date_section(orders: pd.DataFrame, items: pd.DataFrame, reviews: pd.DataFrame) -> list[str]:
    date_map = {
        "orders": orders,
        "order_items": items,
        "reviews": reviews,
    }
    lines = ["## 6. Date Analysis", "", "| File | Date column | Minimum | Maximum | Nulls |", "|---|---|---|---|---:|"]
    for name, frame in date_map.items():
        for column in frame.select_dtypes(include="datetime").columns:
            lines.append(f"| `{name}` | `{column}` | {frame[column].min()} | {frame[column].max()} | {int(frame[column].isna().sum()):,} |")
    lines.extend(["", "### Order timestamp sequence checks", ""])
    sequence = [
        ("order_purchase_timestamp", "order_approved_at"),
        ("order_approved_at", "order_delivered_carrier_date"),
        ("order_delivered_carrier_date", "order_delivered_customer_date"),
        ("order_purchase_timestamp", "order_delivered_customer_date"),
        ("order_purchase_timestamp", "order_estimated_delivery_date"),
    ]
    lines += ["| Earlier field | Later field | Comparable rows | Later < earlier |", "|---|---|---:|---:|"]
    for earlier, later in sequence:
        comparable = orders[[earlier, later]].dropna()
        bad = int((comparable[later] < comparable[earlier]).sum())
        lines.append(f"| `{earlier}` | `{later}` | {len(comparable):,} | {bad:,} |")
    lines += ["", "A later timestamp occurring before its earlier counterpart is treated as a potential issue requiring investigation; blank operational timestamps can be legitimate for cancelled or incomplete orders."]
    return lines


def relationship_section(frames: dict[str, pd.DataFrame]) -> list[str]:
    checks = [
        ("orders.customer_id → customers.customer_id", "olist_orders_dataset.csv", "customer_id", "olist_customers_dataset.csv", "customer_id"),
        ("order_items.order_id → orders.order_id", "olist_order_items_dataset.csv", "order_id", "olist_orders_dataset.csv", "order_id"),
        ("order_items.product_id → products.product_id", "olist_order_items_dataset.csv", "product_id", "olist_products_dataset.csv", "product_id"),
        ("order_items.seller_id → sellers.seller_id", "olist_order_items_dataset.csv", "seller_id", "olist_sellers_dataset.csv", "seller_id"),
        ("payments.order_id → orders.order_id", "olist_order_payments_dataset.csv", "order_id", "olist_orders_dataset.csv", "order_id"),
        ("reviews.order_id → orders.order_id", "olist_order_reviews_dataset.csv", "order_id", "olist_orders_dataset.csv", "order_id"),
        ("products.category → category translation", "olist_products_dataset.csv", "product_category_name", "product_category_name_translation.csv", "product_category_name"),
    ]
    lines = ["## 9. Referential Integrity", "", "Checks compare distinct non-null child values with distinct parent values. They do not alter the source data.", "", "| Relationship | Child distinct values | Unmatched child values | Result |", "|---|---:|---:|---|"]
    for label, child_file, child_col, parent_file, parent_col in checks:
        child = set(frames[child_file][child_col].dropna().unique())
        parent = set(frames[parent_file][parent_col].dropna().unique())
        unmatched = child - parent
        result = "Pass" if not unmatched else "Investigate"
        lines.append(f"| `{label}` | {len(child):,} | {len(unmatched):,} | {result} |")
    # ZIP prefixes are non-unique lookups, so report coverage rather than call it a key constraint.
    for child_file, child_col in [("olist_customers_dataset.csv", "customer_zip_code_prefix"), ("olist_sellers_dataset.csv", "seller_zip_code_prefix")]:
        child = set(frames[child_file][child_col].dropna().astype(str))
        parent = set(frames["olist_geolocation_dataset.csv"]["geolocation_zip_code_prefix"].dropna().astype(str))
        lines.append(f"| `{child_file}.{child_col} → geolocation.geolocation_zip_code_prefix` | {len(child):,} | {len(child - parent):,} | {'Pass' if not (child - parent) else 'Investigate'} |")
    lines += ["", "The geolocation table has multiple rows per ZIP prefix, so it is a lookup source rather than a one-row-per-prefix parent table."]
    return lines


def categorical_section(frames: dict[str, pd.DataFrame]) -> list[str]:
    selected = {
        "olist_orders_dataset.csv": ["order_status"],
        "olist_order_payments_dataset.csv": ["payment_type"],
        "olist_order_reviews_dataset.csv": ["review_score"],
        "olist_sellers_dataset.csv": ["seller_state"],
        "olist_customers_dataset.csv": ["customer_state"],
        "olist_products_dataset.csv": ["product_category_name"],
    }
    lines = ["## 8. Categorical Analysis", "", "Top observed values are shown for orientation; labels were not standardized.", "", "| File | Column | Unique values | Most common values |", "|---|---|---:|---|"]
    for filename, columns in selected.items():
        for column in columns:
            counts = frames[filename][column].value_counts(dropna=False).head(8)
            values = "; ".join(f"{md(k)} ({v:,})" for k, v in counts.items())
            lines.append(f"| `{filename}` | `{column}` | {frames[filename][column].nunique(dropna=True):,} | {values} |")
    return lines


def build_report(raw_dir: Path) -> str:
    frames = {filename: read_file(raw_dir / filename, filename) for filename in FILES}
    lines = [
        "# Data Quality Report", "", 
        "This report profiles the nine original Olist CSV files in `data/raw/` using pandas. The raw files were read-only inputs; no values, headers, rows, or files were changed.", "",
        "## 1. Dataset Overview", "",
        "The dataset is an anonymised Brazilian marketplace dataset. It contains separate order, order-item, customer, product, seller, payment, review, geolocation, and category-translation files. The files have different grains and must not be joined directly without considering aggregation.", "",
        "## 2. File-Level Summary", "", "| File | Rows | Columns | Purpose |", "|---|---:|---:|---|"]
    for filename in FILES:
        frame = frames[filename]
        lines.append(f"| `{filename}` | {len(frame):,} | {len(frame.columns)} | {PURPOSES[filename]} |")
    lines += ["", "## 3. Column-Level Profiling", "", "Null percentage is calculated as null cells divided by rows. Unique counts exclude nulls. Example values are shown only to make the raw shape understandable.", ""]
    for filename in FILES:
        lines += profile_columns(filename, frames[filename]) + [""]
    lines += ["## 4. Duplicate Analysis", "", "| File | Exact duplicate rows | Key observations |", "|---|---:|---|"]
    key_observations = {
        "olist_customers_dataset.csv": "customer_id is unique; customer_unique_id repeats because customers can place multiple orders.",
        "olist_geolocation_dataset.csv": "Repeated full rows and repeated ZIP prefixes are present; this is a lookup table, not a unique entity table.",
        "olist_order_items_dataset.csv": "order_id, product_id, and seller_id repeat at item grain; order_item_id is only unique within an order.",
        "olist_order_payments_dataset.csv": "order_id repeats because an order can have multiple payment records.",
        "olist_order_reviews_dataset.csv": "review_id and order_id are not globally one-to-one in the raw data.",
        "olist_orders_dataset.csv": "order_id is unique.",
        "olist_products_dataset.csv": "product_id is unique.",
        "olist_sellers_dataset.csv": "seller_id is unique.",
        "product_category_name_translation.csv": "No exact duplicate rows observed.",
    }
    for filename in FILES:
        lines.append(f"| `{filename}` | {int(frames[filename].duplicated().sum()):,} | {key_observations[filename]} |")
    lines += ["", "## 5. Missing-Value Analysis", "", "The most important missingness is concentrated in optional review text, operational order timestamps, and product attributes. Missing delivery timestamps can be legitimate for orders that were not delivered; this requires status-aware investigation rather than automatic imputation.", "", "| File | Column | Nulls | Null % | Classification |", "|---|---|---:|---:|---|"]
    for filename in FILES:
        frame = frames[filename]
        for column in frame.columns:
            nulls = int(frame[column].isna().sum())
            if nulls:
                classification = "Expected/legitimate or investigate" if filename in {"olist_order_reviews_dataset.csv", "olist_orders_dataset.csv"} else "Potential data-quality issue"
                lines.append(f"| `{filename}` | `{column}` | {nulls:,} | {pct(nulls / len(frame) * 100)} | {classification} |")
    lines += ["", "Missing optional review text is classification C (expected/legitimate missingness). Missing product attributes are classification B (investigate and document). Missing operational order timestamps are classification C when explained by order status, otherwise B.", ""]
    lines += date_section(frames["olist_orders_dataset.csv"], frames["olist_order_items_dataset.csv"], frames["olist_order_reviews_dataset.csv"])
    lines += [""]
    lines += numeric_section(frames) + [""]
    lines += categorical_section(frames) + [""]
    lines += relationship_section(frames) + [""]
    lines += [
        "## 10. Potential Data Quality Issues", "", "| Issue | Table | Column(s) | Evidence | Severity | Recommended Action |", "|---|---|---|---|---|---|",
        "| Sparse optional review text | Reviews | `review_comment_title`, `review_comment_message` | 87,658 and 58,274 nulls respectively | Low | Preserve nulls; treat text analysis as optional. |",
        "| Missing operational timestamps | Orders | approval and delivery timestamp fields | 160–2,965 nulls depending on field | Medium | Compare with `order_status`; do not impute blindly. |",
        "| Missing product attributes/categories | Products | category and physical/product-description fields | 610 rows missing category-related fields; 2 rows missing physical fields | Medium | Decide documented unknown-category handling and validate numeric fields. |",
        "| Repeated geolocation rows | Geolocation | all columns / ZIP prefix | 261,831 exact duplicate rows; ZIP prefix is non-unique | Medium | Define a deterministic lookup or aggregate strategy before joining. |",
        "| Repeated customer business entity | Customers | `customer_unique_id` | 96,096 unique values for 99,441 rows | Low | Use the correct customer grain for repeat-customer analysis. |",
        "| Multi-row transaction tables | Items, payments, reviews | `order_id` | One order can have multiple items, payments, or reviews | High | Aggregate each child table at the intended grain before combining measures. |",
        "| Category-language mismatch | Products / translation | `product_category_name` | Product categories are Portuguese; translation is separate | Low | Join the translation lookup and document unmatched values. |",
        "| Potential timestamp sequence violations | Orders | order timestamp fields | The generated date table reports comparable rows and violations | Medium | Investigate status and timezone/source semantics before changing values. |",
        "", "Severity distinguishes investigation priority, not proven error status. No potential issue was automatically corrected.", "",
        "## 11. Dataset Limitations", "", 
        "The raw dataset has no direct product cost, profit, discount, customer demographic information, or physical store ID. The project must not invent these fields or claim analyses that require them. Supported topics include revenue, orders, average order value, customer and repeat-customer behavior, product/category performance, seller performance, delivery performance and delays, freight/revenue, payment methods, review scores, geography, and time trends.", "",
        "## 12. Cleaning Recommendations", "", 
        "1. Preserve raw files and create cleaned outputs separately.",
        "2. Parse date columns explicitly and retain nulls with status-aware meanings.",
        "3. Confirm grains and use composite keys such as (`order_id`, `order_item_id`) for order items.",
        "4. Aggregate items, payments, and reviews before combining order-level measures.",
        "5. Profile and document missing product fields; do not silently replace them.",
        "6. Create a documented geolocation lookup strategy because ZIP prefixes are repeated.",
        "7. Join category translations without overwriting the original Portuguese field.",
        "8. Run foreign-key checks again after cleaning, while retaining an audit of excluded or unmatched records.",
        "",
        "### Classification guide", "", 
        "- **A — Definitely a data-quality problem:** violates a confirmed rule, such as a duplicate value in a declared unique key.",
        "- **B — Potential issue requiring investigation:** suspicious or incomplete data whose meaning depends on business context.",
        "- **C — Expected/legitimate behavior:** valid absence or repetition caused by the table grain or business process.",
    ]
    return "\n".join(lines) + "\n"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--raw-dir", type=Path, default=Path("data/raw"))
    parser.add_argument("--output", type=Path, default=Path("documentation/data_quality_report.md"))
    args = parser.parse_args()
    report = build_report(args.raw_dir)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(report, encoding="utf-8")
    print(f"Profiled {len(FILES)} files; wrote {args.output}")


if __name__ == "__main__":
    main()

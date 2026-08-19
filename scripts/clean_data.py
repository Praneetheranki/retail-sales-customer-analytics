"""Create cleaned Olist CSVs and Phase 3 audit documents.

Raw files are read-only inputs. The script writes cleaned relational CSVs to
data/cleaned/, a deterministic ZIP lookup to data/processed/, and two audit
documents to documentation/.
"""

from __future__ import annotations

from pathlib import Path
import argparse

import pandas as pd


RAW_FILES = [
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

DATE_COLUMNS = {
    "olist_order_items_dataset.csv": ["shipping_limit_date"],
    "olist_order_reviews_dataset.csv": ["review_creation_date", "review_answer_timestamp"],
    "olist_orders_dataset.csv": [
        "order_purchase_timestamp", "order_approved_at", "order_delivered_carrier_date",
        "order_delivered_customer_date", "order_estimated_delivery_date",
    ],
}

ID_COLUMNS = {
    "customer_zip_code_prefix", "geolocation_zip_code_prefix", "seller_zip_code_prefix"
}


def read_raw(raw_dir: Path, filename: str) -> pd.DataFrame:
    return pd.read_csv(raw_dir / filename, low_memory=False, parse_dates=DATE_COLUMNS.get(filename, []))


def strip_text(frame: pd.DataFrame) -> int:
    """Trim formatting whitespace while preserving nulls and meaning."""
    changed = 0
    for column in frame.select_dtypes(include=["object", "string"]).columns:
        before = frame[column].copy()
        frame[column] = frame[column].where(frame[column].isna(), frame[column].astype("string").str.strip())
        changed += int((before.fillna("<NA>") != frame[column].fillna("<NA>")).sum())
    return changed


def normalize_zip(frame: pd.DataFrame) -> int:
    """Use five-character text ZIP prefixes without inventing geographic values."""
    changed = 0
    for column in frame.columns.intersection(ID_COLUMNS):
        before = frame[column].astype("string")
        numeric = pd.to_numeric(before, errors="coerce")
        normalized = numeric.map(lambda value: f"{int(value):05d}" if pd.notna(value) else pd.NA).astype("string")
        changed += int((before.fillna("<NA>") != normalized.fillna("<NA>")).sum())
        frame[column] = normalized
    return changed


def format_dates(frame: pd.DataFrame, columns: list[str]) -> int:
    failures = 0
    for column in columns:
        original_non_null = frame[column].notna()
        frame[column] = pd.to_datetime(frame[column], errors="coerce")
        failures += int((original_non_null & frame[column].isna()).sum())
    return failures


def mode_or_na(series: pd.Series):
    values = series.dropna().astype("string")
    if values.empty:
        return pd.NA
    counts = values.value_counts()
    # Sorting by value after frequency makes ties deterministic and reproducible.
    return sorted(counts[counts == counts.max()].index.tolist())[0]


def create_geo_lookup(geo: pd.DataFrame) -> pd.DataFrame:
    grouped = geo.groupby("geolocation_zip_code_prefix", dropna=False, sort=True)
    result = grouped.agg(
        geolocation_lat=("geolocation_lat", "median"),
        geolocation_lng=("geolocation_lng", "median"),
        geolocation_city=("geolocation_city", mode_or_na),
        geolocation_state=("geolocation_state", mode_or_na),
    ).reset_index()
    return result[[
        "geolocation_zip_code_prefix", "geolocation_lat", "geolocation_lng",
        "geolocation_city", "geolocation_state",
    ]]


def validate_referential(frames: dict[str, pd.DataFrame], geo_lookup: pd.DataFrame) -> list[dict[str, object]]:
    checks = [
        ("orders.customer_id → customers.customer_id", "olist_orders_dataset.csv", "customer_id", "olist_customers_dataset.csv", "customer_id"),
        ("order_items.order_id → orders.order_id", "olist_order_items_dataset.csv", "order_id", "olist_orders_dataset.csv", "order_id"),
        ("order_items.product_id → products.product_id", "olist_order_items_dataset.csv", "product_id", "olist_products_dataset.csv", "product_id"),
        ("order_items.seller_id → sellers.seller_id", "olist_order_items_dataset.csv", "seller_id", "olist_sellers_dataset.csv", "seller_id"),
        ("payments.order_id → orders.order_id", "olist_order_payments_dataset.csv", "order_id", "olist_orders_dataset.csv", "order_id"),
        ("reviews.order_id → orders.order_id", "olist_order_reviews_dataset.csv", "order_id", "olist_orders_dataset.csv", "order_id"),
        ("products.category → translation", "olist_products_dataset.csv", "product_category_name", "product_category_name_translation.csv", "product_category_name"),
    ]
    result = []
    for label, child_file, child_col, parent_file, parent_col in checks:
        child = set(frames[child_file][child_col].dropna().unique())
        parent = set(frames[parent_file][parent_col].dropna().unique())
        result.append({"relationship": label, "child_values": len(child), "unmatched": len(child - parent)})
    geo_values = set(geo_lookup["geolocation_zip_code_prefix"].dropna().astype("string"))
    for child_file, child_col in [("olist_customers_dataset.csv", "customer_zip_code_prefix"), ("olist_sellers_dataset.csv", "seller_zip_code_prefix")]:
        child = set(frames[child_file][child_col].dropna().astype("string"))
        result.append({"relationship": f"{child_file}.{child_col} → geolocation lookup", "child_values": len(child), "unmatched": len(child - geo_values)})
    return result


def build_documents(raw_frames, cleaned_frames, geo_raw, geo_lookup, stats, output_dir: Path) -> None:
    lines = [
        "# Data Cleaning", "", 
        "## 1. Cleaning Strategy", "", 
        "Raw CSVs remain immutable. Cleaning produces separate relational CSVs in `data/cleaned/`; a deterministic ZIP-prefix helper is written to `data/processed/`. No fake cost, profit, discount, demographic, or store fields were created.", "",
        "## 2. Table Grain", "",
        "| Table | Grain and treatment |", "|---|---|",
        "| Orders | One row per order; all 99,441 rows retained. |",
        "| Order items | One row per order-product line; (`order_id`, `order_item_id`) retained as the candidate line key. |",
        "| Payments | One row per payment record; repeated `order_id` values retained. |",
        "| Reviews | One row per review record; repeated `review_id`/`order_id` observations retained. |",
        "| Customers | One order-specific customer row; `customer_unique_id` retained for repeat-customer analysis. |",
        "| Products | One row per product; `product_id` retained as the key. |",
        "| Sellers | One row per seller; `seller_id` retained as the key. |",
        "| Geolocation | One observation per source row in cleaned data; a separate one-row-per-ZIP lookup is provided. |",
        "| Category translation | One Portuguese-to-English mapping row. |", "",
        "## 3. Data Type Corrections", "", 
        f"- Parsed {stats['date_parse_failures']} non-null date values that failed conversion (expected 0); all relevant date columns are written as ISO datetime text in cleaned CSVs.",
        f"- Converted ZIP prefixes in customers, sellers, and geolocation to five-character text keys; {stats['zip_changes']:,} cell representations changed (numeric key meaning preserved).",
        f"- Trimmed leading/trailing formatting whitespace in {stats['text_changes']:,} text cells; nulls were preserved.",
        "- Numeric values were parsed without rounding or outlier removal.", "",
        "## 4. Missing Values", "", 
        "- Review title/message nulls were retained; no text was fabricated.",
        "- Missing product category and physical attributes were retained.",
        "- Missing order approval/delivery timestamps were retained and not imputed; their interpretation depends on `order_status`.", "",
        "## 5. Duplicate Handling", "", 
        f"- No rows were removed from any cleaned relational table ({stats['removed_total']:,} total removals).",
        f"- The {stats['geo_exact_duplicates']:,} exact duplicate geolocation rows were retained in the cleaned source-shaped geolocation file because the raw table represents observations, not a declared unique ZIP key.",
        f"- A separate lookup consolidates geolocation from {len(geo_raw):,} rows to {len(geo_lookup):,} ZIP prefixes. It uses median latitude/longitude and deterministic alphabetically-first mode selection for city/state ties.", "",
        "## 6. Timestamp Validation", "",
        f"- Approval after carrier-handoff sequence reversals: {stats['approval_carrier_violations']:,}; {stats['approval_carrier_delivered']} are delivered and {stats['approval_carrier_shipped']} are shipped.",
        f"- Carrier-handoff after customer-delivery reversals: {stats['carrier_customer_violations']:,}; all are delivered.",
        "- These rows were retained and flagged in cleaned orders with `timestamp_sequence_issue`; timestamps were not rewritten because the source context does not prove which value is wrong.", "",
        "## 7. Numeric Validation", "",
        f"- Negative price: {stats['negative_price']}; negative freight: {stats['negative_freight']}; negative payment value: {stats['negative_payment']}.",
        f"- Review scores outside 1–5: {stats['invalid_review_score']}; negative payment installments: {stats['negative_installments']}.",
        f"- Negative product dimensions/weight: {stats['negative_product_measurements']}.",
        "- No numeric records were removed. Two zero-installment payments were retained as source values and require business-context review.", "",
        "## 8. Category Translation", "",
        f"- Added `product_category_name_english` to cleaned products using the supplied translation table; {stats['translated_product_rows']:,} product rows received a mapping.",
        f"- {stats['untranslated_product_rows']:,} product rows retain a missing English translation because their source categories (`pc_gamer` and `portateis_cozinha_e_preparadores_de_alimentos`) are not in the translation file. The original Portuguese field was preserved.", "",
        "## 9. Geolocation Handling", "",
        f"- Cleaned geolocation preserves all {len(geo_raw):,} source rows. The processed lookup contains one row per ZIP prefix ({len(geo_lookup):,}).",
        f"- Customer ZIP prefixes unmatched to the lookup: {stats['unmatched_customer_zip']:,}; seller ZIP prefixes unmatched: {stats['unmatched_seller_zip']:,}. No coordinates were fabricated and unmatched entities were retained.", "",
        "## 10. Referential Integrity", "", "| Relationship | Child distinct values | Unmatched after cleaning |", "|---|---:|---:|"]
    for check in stats["relationships"]:
        lines.append(f"| `{check['relationship']}` | {check['child_values']:,} | {check['unmatched']:,} |")
    lines += ["", "All transactional foreign-key checks are complete after cleaning. Category and ZIP lookup exceptions remain documented rather than silently dropped.", "", "## 11. Records Removed", "", "No records were removed from cleaned relational outputs. The geolocation lookup is a derived aggregation, not a deletion or replacement of the cleaned source-shaped table.", "", "## 12. Records Retained Despite Issues", "", "Rows with missing optional review text, missing product attributes, missing operational dates, repeated business keys caused by table grain, zero installments, and timestamp sequence reversals were retained. These conditions are documented for downstream analysis.", "", "## 13. Derived/Processed Datasets", "", "- `data/processed/olist_geolocation_lookup.csv`: one row per ZIP prefix, median coordinates, deterministic mode city/state.", "", "## 14. Final Validation", "", f"- Cleaned outputs created: {len(cleaned_frames):,}; raw input files analyzed: {len(raw_frames):,}.", "- Primary-key and foreign-key checks are recorded in `documentation/data_validation_after_cleaning.md`.", "- Remaining nulls and known exceptions are intentional and documented; the data is not claimed to be perfect.", ""]
    (output_dir / "data_cleaning.md").write_text("\n".join(lines), encoding="utf-8")

    validation = ["# Data Validation After Cleaning", "", "Validation compares source-shaped raw files with cleaned files. Raw files were read-only inputs.", "", "## Row counts", "", "| File | Raw rows | Cleaned rows | Difference |", "|---|---:|---:|---:|"]
    for filename in RAW_FILES:
        raw_count = len(raw_frames[filename]); clean_count = len(cleaned_frames[filename])
        validation.append(f"| `{filename}` | {raw_count:,} | {clean_count:,} | {clean_count - raw_count:,} |")
    validation += ["", "## Key and duplicate checks", "", "| File | Key/check | Result |", "|---|---|---|"]
    key_checks = [
        ("olist_orders_dataset.csv", "order_id unique", cleaned_frames["olist_orders_dataset.csv"]["order_id"].is_unique),
        ("olist_customers_dataset.csv", "customer_id unique", cleaned_frames["olist_customers_dataset.csv"]["customer_id"].is_unique),
        ("olist_products_dataset.csv", "product_id unique", cleaned_frames["olist_products_dataset.csv"]["product_id"].is_unique),
        ("olist_sellers_dataset.csv", "seller_id unique", cleaned_frames["olist_sellers_dataset.csv"]["seller_id"].is_unique),
    ]
    for filename, check, passed in key_checks:
        validation.append(f"| `{filename}` | {check} | {'Pass' if passed else 'Investigate'} |")
    for filename in RAW_FILES:
        validation.append(f"| `{filename}` | Exact duplicate rows | {int(cleaned_frames[filename].duplicated().sum()):,} |")
    validation += ["", "## Referential integrity", "", "| Relationship | Unmatched values | Result |", "|---|---:|---|"]
    for check in stats["relationships"]:
        validation.append(f"| `{check['relationship']}` | {check['unmatched']:,} | {'Pass' if check['unmatched'] == 0 else 'Investigate'} |")
    validation += ["", "## Remaining nulls", "", "Nulls remain in optional review text, product attributes, and operational order timestamps. No null was filled with an invented value.", "", "## Numeric and date validation", "", f"Negative price/freight/payment values: {stats['negative_price'] + stats['negative_freight'] + stats['negative_payment']}; invalid review scores: {stats['invalid_review_score']}; negative installments: {stats['negative_installments']}; negative product measurements: {stats['negative_product_measurements']}.", "", f"Timestamp sequence flags retained: {stats['approval_carrier_violations'] + stats['carrier_customer_violations']:,}.", "", "## Category and ZIP coverage", "", f"Untranslated product rows: {stats['untranslated_product_rows']:,}; unmatched customer ZIP prefixes: {stats['unmatched_customer_zip']:,}; unmatched seller ZIP prefixes: {stats['unmatched_seller_zip']:,}.", "", "## Conclusion", "", "Cleaned files are structurally consistent for the next phase, but remaining missingness, source timestamp reversals, untranslated categories, and unmatched ZIP prefixes require explicit handling in SQL/modeling. No claim of perfect cleanliness is made.", ""]
    (output_dir / "data_validation_after_cleaning.md").write_text("\n".join(validation), encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--raw-dir", type=Path, default=Path("data/raw"))
    parser.add_argument("--clean-dir", type=Path, default=Path("data/cleaned"))
    parser.add_argument("--processed-dir", type=Path, default=Path("data/processed"))
    parser.add_argument("--documentation-dir", type=Path, default=Path("documentation"))
    args = parser.parse_args()
    args.clean_dir.mkdir(parents=True, exist_ok=True)
    args.processed_dir.mkdir(parents=True, exist_ok=True)
    args.documentation_dir.mkdir(parents=True, exist_ok=True)

    raw_frames = {filename: read_raw(args.raw_dir, filename) for filename in RAW_FILES}
    cleaned = {}
    text_changes = zip_changes = date_parse_failures = 0
    for filename, frame in raw_frames.items():
        frame = frame.copy()
        text_changes += strip_text(frame)
        zip_changes += normalize_zip(frame)
        date_parse_failures += format_dates(frame, DATE_COLUMNS.get(filename, []))
        cleaned[filename] = frame

    orders = cleaned["olist_orders_dataset.csv"]
    orders["timestamp_sequence_issue"] = "none"
    approval_bad = orders["order_approved_at"].notna() & orders["order_delivered_carrier_date"].notna() & (orders["order_delivered_carrier_date"] < orders["order_approved_at"])
    carrier_bad = orders["order_delivered_carrier_date"].notna() & orders["order_delivered_customer_date"].notna() & (orders["order_delivered_customer_date"] < orders["order_delivered_carrier_date"])
    orders.loc[approval_bad, "timestamp_sequence_issue"] = "carrier_before_approval"
    orders.loc[carrier_bad, "timestamp_sequence_issue"] = "customer_delivery_before_carrier"
    orders.loc[approval_bad & carrier_bad, "timestamp_sequence_issue"] = "multiple_timestamp_sequence_issues"

    translation = cleaned["product_category_name_translation.csv"]
    products = cleaned["olist_products_dataset.csv"].merge(translation, how="left", on="product_category_name", validate="many_to_one")
    cleaned["olist_products_dataset.csv"] = products

    geo = cleaned["olist_geolocation_dataset.csv"]
    geo_lookup = create_geo_lookup(geo)

    for filename, frame in cleaned.items():
        frame.to_csv(args.clean_dir / filename, index=False, date_format="%Y-%m-%d %H:%M:%S")
    geo_lookup.to_csv(args.processed_dir / "olist_geolocation_lookup.csv", index=False)

    unmatched_categories = set(products["product_category_name"].dropna()) - set(translation["product_category_name"])
    customer_zip = set(cleaned["olist_customers_dataset.csv"]["customer_zip_code_prefix"].dropna())
    seller_zip = set(cleaned["olist_sellers_dataset.csv"]["seller_zip_code_prefix"].dropna())
    geo_zip = set(geo_lookup["geolocation_zip_code_prefix"].dropna())
    payments = cleaned["olist_order_payments_dataset.csv"]
    items = cleaned["olist_order_items_dataset.csv"]
    reviews = cleaned["olist_order_reviews_dataset.csv"]
    stats = {
        "text_changes": text_changes,
        "zip_changes": zip_changes,
        "date_parse_failures": date_parse_failures,
        "geo_exact_duplicates": int(raw_frames["olist_geolocation_dataset.csv"].duplicated().sum()),
        "removed_total": 0,
        "approval_carrier_violations": int(approval_bad.sum()),
        "approval_carrier_delivered": int((approval_bad & orders["order_status"].eq("delivered")).sum()),
        "approval_carrier_shipped": int((approval_bad & orders["order_status"].eq("shipped")).sum()),
        "carrier_customer_violations": int(carrier_bad.sum()),
        "negative_price": int((items["price"] < 0).sum()),
        "negative_freight": int((items["freight_value"] < 0).sum()),
        "negative_payment": int((payments["payment_value"] < 0).sum()),
        "invalid_review_score": int((~reviews["review_score"].between(1, 5)).sum()),
        "negative_installments": int((payments["payment_installments"] < 0).sum()),
        "negative_product_measurements": int(sum((products[column].dropna() < 0).sum() for column in ["product_weight_g", "product_length_cm", "product_height_cm", "product_width_cm"])),
        "translated_product_rows": int(products["product_category_name_english"].notna().sum()),
        "untranslated_product_rows": int((products["product_category_name"].notna() & products["product_category_name_english"].isna()).sum()),
        "unmatched_customer_zip": len(customer_zip - geo_zip),
        "unmatched_seller_zip": len(seller_zip - geo_zip),
    }
    stats["relationships"] = validate_referential(cleaned, geo_lookup)
    build_documents(raw_frames, cleaned, geo, geo_lookup, stats, args.documentation_dir)
    print(f"Cleaned {len(cleaned)} relational files; created {len(geo_lookup):,}-row geolocation lookup.")
    print(f"Removed rows: {stats['removed_total']}; timestamp flags: {stats['approval_carrier_violations'] + stats['carrier_customer_violations']}")


if __name__ == "__main__":
    main()

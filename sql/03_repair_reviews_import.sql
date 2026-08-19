-- Retail Sales & Customer Analytics
-- Phase 4: Targeted repair for the reviews import discrepancy
--
-- Purpose:
-- The cleaned reviews CSV has 99,224 rows, but the MySQL reviews table was
-- reported with 99,222 rows. The issue is isolated to a valid review comment
-- ending with a literal backslash followed by two valid review records.
--
-- This script does not modify source CSV files. It preserves existing review
-- records, corrects the one affected anchor row to match the cleaned CSV, and
-- inserts the two missing cleaned review records only if they are absent.

USE retail_sales_analytics;

-- ============================================================
-- 1. Inspect table definitions and current backup status
-- ============================================================

SHOW CREATE TABLE reviews;
SHOW CREATE TABLE reviews_backup_phase4;

SELECT COUNT(*) AS current_reviews_count
FROM reviews;

SELECT COUNT(*) AS backup_reviews_count
FROM reviews_backup_phase4;

-- Confirm the affected records before repair.
SELECT review_record_id, review_id, order_id, review_score,
       review_comment_title, review_comment_message,
       review_creation_date, review_answer_timestamp
FROM reviews
WHERE review_id IN (
    '636b237e87574ba29654deaba9eb9797',
    '29a50943bdeaba02e4a222241a4b583a',
    'ceef71ec8c12263b2435a71d581b4716'
)
   OR review_comment_message LIKE '%29a50943bdeaba02e4a222241a4b583a%'
   OR review_comment_message LIKE '%ceef71ec8c12263b2435a71d581b4716%';

-- Extra non-overwriting backup of the current state before this repair.
CREATE TABLE IF NOT EXISTS reviews_backup_before_repair_phase4 AS
SELECT *
FROM reviews;

SELECT COUNT(*) AS before_repair_backup_count
FROM reviews_backup_before_repair_phase4;

-- ============================================================
-- 2. Repair the isolated import issue
-- ============================================================

START TRANSACTION;

-- The anchor review exists, but may have been imported with swallowed text and
-- shifted dates. Update it to exactly match the cleaned CSV record.
UPDATE reviews
SET
    order_id = 'd7361a834a2dd8db2f6f133ce291ab6b',
    review_score = 2,
    review_comment_title = NULL,
    review_comment_message = 'foi escrito que o produto já foi entregue, mas não chegou nada :\\',
    review_creation_date = '2017-03-04 00:00:00',
    review_answer_timestamp = '2017-03-09 22:01:37'
WHERE review_id = '636b237e87574ba29654deaba9eb9797'
  AND order_id = 'd7361a834a2dd8db2f6f133ce291ab6b';

-- Insert missing review 1 only if that exact cleaned review record is absent.
INSERT INTO reviews (
    review_id, order_id, review_score, review_comment_title,
    review_comment_message, review_creation_date, review_answer_timestamp
)
SELECT
    '29a50943bdeaba02e4a222241a4b583a',
    'f63f9a7699e3674c80a4ba92e56dfbb8',
    5,
    NULL,
    'Minha primeira compra to satisfeito muito bom',
    '2017-10-11 00:00:00',
    '2017-10-11 15:56:12'
WHERE NOT EXISTS (
    SELECT 1
    FROM reviews
    WHERE review_id = '29a50943bdeaba02e4a222241a4b583a'
      AND order_id = 'f63f9a7699e3674c80a4ba92e56dfbb8'
);

-- Insert missing review 2 only if that exact cleaned review record is absent.
INSERT INTO reviews (
    review_id, order_id, review_score, review_comment_title,
    review_comment_message, review_creation_date, review_answer_timestamp
)
SELECT
    'ceef71ec8c12263b2435a71d581b4716',
    '6a8e811c00442dbe2725f7a4edefd6c9',
    1,
    'Problema com a entrega',
    'O produto não foi entregue. \r\n\r\nEm 19/04 os Correios informaram que houve um imprevisto na entrega.\r\n\r\nSolicitei o estorno da compra e estou aguardando as devidas providências.',
    '2018-05-04 00:00:00',
    '2018-05-04 13:13:54'
WHERE NOT EXISTS (
    SELECT 1
    FROM reviews
    WHERE review_id = 'ceef71ec8c12263b2435a71d581b4716'
      AND order_id = '6a8e811c00442dbe2725f7a4edefd6c9'
);

COMMIT;

-- ============================================================
-- 3. Validate repair
-- ============================================================

SELECT COUNT(*) AS final_reviews_count
FROM reviews;

SELECT review_record_id, review_id, order_id, review_score,
       review_comment_title, review_comment_message,
       RIGHT(review_comment_message, 5) AS comment_ending,
       review_creation_date, review_answer_timestamp
FROM reviews
WHERE review_id IN (
    '636b237e87574ba29654deaba9eb9797',
    '29a50943bdeaba02e4a222241a4b583a',
    'ceef71ec8c12263b2435a71d581b4716'
)
ORDER BY review_id, order_id;


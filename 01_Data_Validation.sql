-- ============================================================
-- FoodPulse Consumer Intelligence
-- FILE 01: DATA VALIDATION
-- ============================================================
-- Purpose : Audit all three raw tables before any cleaning.
--           Every check below has a business reason and an
--           expected finding documented alongside it.
-- Tables  : order_journey_raw
--           customer_reviews_raw
--           engagement_data_raw
-- ============================================================


-- ============================================================
-- SECTION A : order_journey_raw
-- ============================================================

-- A1. Row count & date range
SELECT
    COUNT(*)                        AS total_rows,
    COUNT(DISTINCT CustomerID)      AS unique_customers,
    COUNT(DISTINCT Restaurant)      AS unique_restaurants,
    MIN(VisitDate)                  AS earliest_date,
    MAX(VisitDate)                  AS latest_date
FROM order_journey_raw;
-- Expected: ~15,200 rows, 12 restaurants, date range 2023-2025


-- A2. Primary key: is JourneyID unique?
SELECT JourneyID, COUNT(*) AS cnt
FROM order_journey_raw
GROUP BY JourneyID
HAVING COUNT(*) > 1;
-- Expected: 0 rows — JourneyID is technically unique
-- BUT this does NOT catch logical/business duplicates (see A3)


-- A3. Logical duplicate detection (mirrors ShopEasy ROW_NUMBER approach)
-- Two rows are a logical duplicate if same customer visited the same
-- restaurant on the same date AND reached the same stage.
SELECT
    CustomerID, Restaurant, VisitDate, Stage, COUNT(*) AS occurrences
FROM order_journey_raw
GROUP BY CustomerID, Restaurant, VisitDate, Stage
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;
-- Expected: ~85 logical duplicates that the PK would miss


-- A4. NULL check — which columns have nulls and why?
SELECT
    SUM(CASE WHEN JourneyID    IS NULL THEN 1 ELSE 0 END) AS null_JourneyID,
    SUM(CASE WHEN CustomerID   IS NULL THEN 1 ELSE 0 END) AS null_CustomerID,
    SUM(CASE WHEN Restaurant   IS NULL THEN 1 ELSE 0 END) AS null_Restaurant,
    SUM(CASE WHEN Stage        IS NULL THEN 1 ELSE 0 END) AS null_Stage,
    SUM(CASE WHEN Action       IS NULL THEN 1 ELSE 0 END) AS null_Action,
    SUM(CASE WHEN Duration_sec IS NULL THEN 1 ELSE 0 END) AS null_Duration,
    SUM(CASE WHEN OrderValue   IS NULL THEN 1 ELSE 0 END) AS null_OrderValue
FROM order_journey_raw;
-- Expected: Duration_sec NULLs for all Drop-off rows (intentional)
-- OrderValue NULLs for any row that did not result in Purchased


-- A5. Confirm NULLs in Duration_sec belong 100% to Drop-off rows
SELECT Action, COUNT(*) AS row_count
FROM order_journey_raw
WHERE Duration_sec IS NULL
GROUP BY Action;
-- Expected: Only "Drop-off" rows have NULL Duration


-- A6. Stage casing issues (COLLATE forces case-sensitive comparison)
-- Standard SELECT DISTINCT will hide lowercase variants
SELECT DISTINCT Stage COLLATE Latin1_General_CS_AS AS stage_variants
FROM order_journey_raw
ORDER BY stage_variants;
-- Expected: "browse", "checkout" type variants visible here
-- UPPER(Stage) will fix these in cleaning


-- A7. Valid Action values
SELECT DISTINCT Action FROM order_journey_raw;
-- Expected: Continue | Drop-off | Purchased only


-- A8. Funnel stage distribution — sanity check
SELECT Stage, Action, COUNT(*) AS count
FROM order_journey_raw
GROUP BY Stage, Action
ORDER BY Stage, Action;


-- A9. Conversion rate (raw, before cleaning)
SELECT
    ROUND(
        100.0 * SUM(CASE WHEN Action = 'Purchased' THEN 1 ELSE 0 END)
        / COUNT(DISTINCT CustomerID), 2
    ) AS raw_conversion_pct
FROM order_journey_raw;


-- ============================================================
-- SECTION B : customer_reviews_raw
-- ============================================================

-- B1. Row count overview
SELECT
    COUNT(*)                    AS total_reviews,
    COUNT(DISTINCT CustomerID)  AS unique_reviewers,
    COUNT(DISTINCT Restaurant)  AS restaurants_reviewed,
    ROUND(AVG(CAST(Rating AS FLOAT)), 2) AS avg_rating,
    MIN(ReviewDate)             AS first_review,
    MAX(ReviewDate)             AS last_review
FROM customer_reviews_raw;


-- B2. Rating distribution
SELECT
    Rating,
    COUNT(*) AS count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct
FROM customer_reviews_raw
GROUP BY Rating
ORDER BY Rating;
-- Expected: Majority 4-5 star, ~25% 1-2 star


-- B3. Leading/trailing whitespace in ReviewText
SELECT COUNT(*) AS reviews_with_whitespace
FROM customer_reviews_raw
WHERE ReviewText != TRIM(ReviewText);
-- Expected: ~200 rows — needs TRIM()


-- B4. Null or empty ReviewText
SELECT COUNT(*) AS empty_reviews
FROM customer_reviews_raw
WHERE ReviewText IS NULL OR LTRIM(RTRIM(ReviewText)) = '';


-- B5. Reviews per restaurant — check for imbalance
SELECT Restaurant, COUNT(*) AS review_count
FROM customer_reviews_raw
GROUP BY Restaurant
ORDER BY review_count DESC;


-- B6. Average rating per restaurant
SELECT
    Restaurant,
    ROUND(AVG(CAST(Rating AS FLOAT)), 2) AS avg_rating,
    COUNT(*) AS review_count
FROM customer_reviews_raw
GROUP BY Restaurant
ORDER BY avg_rating ASC;
-- Restaurants with avg < 3.5 are underperforming


-- ============================================================
-- SECTION C : engagement_data_raw
-- ============================================================

-- C1. Overview
SELECT
    COUNT(*)                    AS total_rows,
    COUNT(DISTINCT Restaurant)  AS restaurants,
    COUNT(DISTINCT CampaignName) AS campaigns,
    MIN(EngagementDate)         AS first_date,
    MAX(EngagementDate)         AS last_date
FROM engagement_data_raw;


-- C2. ContentType casing variants (same COLLATE trick)
SELECT DISTINCT ContentType COLLATE Latin1_General_CS_AS AS content_variants
FROM engagement_data_raw
ORDER BY content_variants;
-- Expected: "PUSH NOTIFICATION", "Push Notification" visible as separate values


-- C3. Impressions_Raw combined column issue
-- Some rows have the format "14500-2800" (impressions-clicks merged)
SELECT COUNT(*) AS combined_column_rows
FROM engagement_data_raw
WHERE CHARINDEX('-', CAST(Impressions_Raw AS VARCHAR)) > 0;
-- Expected: ~12% of rows — needs splitting into two integer columns


-- C4. NULL Clicks where column is combined
SELECT COUNT(*) AS null_clicks_count
FROM engagement_data_raw
WHERE Clicks_Raw IS NULL;


-- C5. Quarter distribution — check for seasonal imbalance
SELECT Quarter, COUNT(*) AS row_count
FROM engagement_data_raw
GROUP BY Quarter
ORDER BY Quarter;


-- C6. Engagement metrics by Quarter (pre-cleaning trend)
SELECT
    Quarter,
    AVG(CAST(Saves AS INT)) AS avg_saves
FROM engagement_data_raw
WHERE Impressions_Raw NOT LIKE '%-%'  -- exclude combined rows
GROUP BY Quarter
ORDER BY Quarter;
-- Expected: Q1 highest, progressive decay toward Q4


-- ============================================================
-- DATA QUALITY AUDIT SUMMARY
-- ============================================================
/*
Table                  | Issue                        | Finding              | Action
-----------------------|------------------------------|----------------------|---------------------------
order_journey_raw      | Logical duplicates           | ~85 (PK-invisible)   | ROW_NUMBER() dedup
order_journey_raw      | NULL Duration_sec            | All Drop-off rows    | Preserve — intentional
order_journey_raw      | Stage casing variants        | ~40 rows lowercase   | UPPER(Stage)
customer_reviews_raw   | Whitespace in ReviewText     | ~200 rows            | TRIM() + REPLACE()
engagement_data_raw    | ContentType casing variants  | 3 variants per value | Standardise via UPPER
engagement_data_raw    | Combined Impressions-Clicks  | ~12% of rows         | Split into 2 columns
*/

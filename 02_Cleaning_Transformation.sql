-- ============================================================
-- FoodPulse Consumer Intelligence
-- FILE 02: DATA CLEANING & TRANSFORMATION
-- ============================================================
-- Purpose : Fix every issue found in 01_Data_Validation.sql
--           and build cleaned, analysis-ready tables plus a
--           shared Calendar dimension for cross-filtering.
-- Output  : order_journey_cleaned
--           customer_reviews_cleaned
--           engagement_data_cleaned
--           dim_calendar
--           product_health_scorecard  (composite restaurant score)
-- ============================================================


-- ============================================================
-- SECTION A : Clean order_journey_raw
-- ============================================================

-- Step 1: Fix Stage casing + remove logical duplicates
-- ROW_NUMBER() assigns rank=1 to first occurrence per logical key
-- All rank > 1 rows are dropped.

DROP TABLE IF EXISTS order_journey_deduped;

CREATE TABLE order_journey_deduped AS
SELECT *
FROM (
    SELECT
        JourneyID,
        CustomerID,
        Restaurant,
        Cuisine,
        VisitDate,
        Channel,
        City,
        AgeGroup,
        UPPER(TRIM(Stage))  AS Stage,     -- Fix casing: "browse" → "BROWSE"
        UPPER(TRIM(Action)) AS Action,
        Duration_sec,
        OrderValue,
        ROW_NUMBER() OVER (
            PARTITION BY CustomerID, Restaurant, VisitDate, Stage
            ORDER BY JourneyID
        ) AS rn
    FROM order_journey_raw
)
WHERE rn = 1;

-- Step 2: Create final cleaned table (drop helper column rn)
DROP TABLE IF EXISTS order_journey_cleaned;

CREATE TABLE order_journey_cleaned AS
SELECT
    JourneyID,
    CustomerID,
    Restaurant,
    Cuisine,
    DATE(VisitDate)    AS VisitDate,
    Channel,
    City,
    AgeGroup,
    Stage,
    Action,
    Duration_sec,      -- NULLs preserved — they are intentional Drop-off nulls
    OrderValue
FROM order_journey_deduped;

-- Validation check after cleaning
SELECT
    (SELECT COUNT(*) FROM order_journey_raw)     AS raw_count,
    (SELECT COUNT(*) FROM order_journey_cleaned) AS cleaned_count,
    (SELECT COUNT(*) FROM order_journey_raw)
     - (SELECT COUNT(*) FROM order_journey_cleaned) AS rows_removed;
-- Expected: ~85 rows removed (logical duplicates)


-- ============================================================
-- SECTION B : Clean customer_reviews_raw
-- ============================================================

DROP TABLE IF EXISTS customer_reviews_cleaned;

CREATE TABLE customer_reviews_cleaned AS
SELECT
    ReviewID,
    CustomerID,
    Restaurant,
    Cuisine,
    AgeGroup,
    -- Remove leading/trailing spaces and internal double-spaces
    TRIM(REPLACE(REPLACE(ReviewText, '  ', ' '), '   ', ' ')) AS ReviewText,
    CAST(Rating AS INTEGER) AS Rating,
    DATE(ReviewDate) AS ReviewDate
FROM customer_reviews_raw
WHERE ReviewText IS NOT NULL
  AND TRIM(ReviewText) != '';

SELECT
    (SELECT COUNT(*) FROM customer_reviews_raw)     AS raw_count,
    (SELECT COUNT(*) FROM customer_reviews_cleaned) AS cleaned_count;
-- Expected: same count — only structural cleaning, no rows dropped


-- ============================================================
-- SECTION C : Clean engagement_data_raw
-- ============================================================
-- Key fix: split "14500-2800" combined column into two integers

DROP TABLE IF EXISTS engagement_data_cleaned;

CREATE TABLE engagement_data_cleaned AS
SELECT
    EngagementID,
    Restaurant,
    -- Fix ContentType casing variants
    CASE
        WHEN UPPER(TRIM(ContentType)) = 'PUSH NOTIFICATION' THEN 'Push Notification'
        WHEN UPPER(TRIM(ContentType)) = 'SOCIAL MEDIA'      THEN 'Social Media'
        WHEN UPPER(TRIM(ContentType)) = 'EMAIL CAMPAIGN'    THEN 'Email Campaign'
        WHEN UPPER(TRIM(ContentType)) = 'IN-APP BANNER'     THEN 'In-App Banner'
        ELSE TRIM(ContentType)
    END AS ContentType,
    CampaignName,
    DATE(EngagementDate) AS EngagementDate,
    Quarter,
    -- Split combined "impressions-clicks" column
    CASE
        WHEN INSTR(CAST(Impressions_Raw AS TEXT), '-') > 0
        THEN CAST(SUBSTR(CAST(Impressions_Raw AS TEXT), 1,
             INSTR(CAST(Impressions_Raw AS TEXT), '-') - 1) AS INTEGER)
        ELSE CAST(Impressions_Raw AS INTEGER)
    END AS Impressions,
    CASE
        WHEN Clicks_Raw IS NULL AND INSTR(CAST(Impressions_Raw AS TEXT), '-') > 0
        THEN CAST(SUBSTR(CAST(Impressions_Raw AS TEXT),
             INSTR(CAST(Impressions_Raw AS TEXT), '-') + 1) AS INTEGER)
        ELSE CAST(Clicks_Raw AS INTEGER)
    END AS Clicks,
    CAST(Saves AS INTEGER) AS Saves,
    City
FROM engagement_data_raw;

-- Validate no more combined columns
SELECT COUNT(*) AS still_combined
FROM engagement_data_cleaned
WHERE TYPEOF(Impressions) != 'integer';
-- Expected: 0


-- ============================================================
-- SECTION D : Calendar Dimension
-- ============================================================
-- Shared date table so a single slicer cross-filters all 3 fact tables

DROP TABLE IF EXISTS dim_calendar;

CREATE TABLE dim_calendar AS
WITH RECURSIVE dates(d) AS (
    SELECT DATE('2023-01-01')
    UNION ALL
    SELECT DATE(d, '+1 day')
    FROM dates
    WHERE d < DATE('2025-12-31')
)
SELECT
    d                                  AS DateKey,
    STRFTIME('%Y', d)                  AS Year,
    CAST(STRFTIME('%m', d) AS INTEGER) AS MonthNum,
    CASE CAST(STRFTIME('%m', d) AS INTEGER)
        WHEN 1 THEN 'January'   WHEN 2 THEN 'February'
        WHEN 3 THEN 'March'     WHEN 4 THEN 'April'
        WHEN 5 THEN 'May'       WHEN 6 THEN 'June'
        WHEN 7 THEN 'July'      WHEN 8 THEN 'August'
        WHEN 9 THEN 'September' WHEN 10 THEN 'October'
        WHEN 11 THEN 'November' WHEN 12 THEN 'December'
    END AS MonthName,
    'Q' || CAST((CAST(STRFTIME('%m', d) AS INTEGER) - 1) / 3 + 1 AS TEXT) AS Quarter,
    STRFTIME('%Y', d) || '-Q' ||
        CAST((CAST(STRFTIME('%m', d) AS INTEGER) - 1) / 3 + 1 AS TEXT) AS YearQuarter,
    CASE CAST(STRFTIME('%w', d) AS INTEGER)
        WHEN 0 THEN 'Sunday'    WHEN 1 THEN 'Monday'
        WHEN 2 THEN 'Tuesday'   WHEN 3 THEN 'Wednesday'
        WHEN 4 THEN 'Thursday'  WHEN 5 THEN 'Friday'
        WHEN 6 THEN 'Saturday'
    END AS DayOfWeek,
    CASE WHEN CAST(STRFTIME('%w', d) AS INTEGER) IN (0, 6)
         THEN 'Weekend' ELSE 'Weekday' END AS DayType
FROM dates;

SELECT COUNT(*) AS calendar_rows FROM dim_calendar;
-- Expected: 1096 rows (3 full years)


-- ============================================================
-- SECTION E : Funnel Analysis View
-- ============================================================

DROP VIEW IF EXISTS vw_funnel_analysis;

CREATE VIEW vw_funnel_analysis AS
SELECT
    Restaurant,
    Cuisine,
    Stage,
    COUNT(*) AS stage_entries,
    SUM(CASE WHEN Action = 'DROP-OFF' THEN 1 ELSE 0 END)  AS drop_offs,
    SUM(CASE WHEN Action = 'PURCHASED' THEN 1 ELSE 0 END) AS purchases,
    ROUND(100.0 * SUM(CASE WHEN Action = 'DROP-OFF' THEN 1 ELSE 0 END)
          / NULLIF(COUNT(*), 0), 2) AS dropoff_rate_pct
FROM order_journey_cleaned
GROUP BY Restaurant, Cuisine, Stage;


-- ============================================================
-- SECTION F : Conversion Rate by Restaurant
-- ============================================================

DROP VIEW IF EXISTS vw_conversion_by_restaurant;

CREATE VIEW vw_conversion_by_restaurant AS
SELECT
    Restaurant,
    Cuisine,
    COUNT(DISTINCT CustomerID)                               AS unique_visitors,
    SUM(CASE WHEN Action = 'PURCHASED' THEN 1 ELSE 0 END)  AS total_orders,
    ROUND(
        100.0 * SUM(CASE WHEN Action = 'PURCHASED' THEN 1 ELSE 0 END)
        / NULLIF(COUNT(DISTINCT CustomerID), 0), 2
    ) AS conversion_rate_pct,
    ROUND(AVG(CASE WHEN OrderValue IS NOT NULL
              THEN OrderValue END), 2)                       AS avg_order_value
FROM order_journey_cleaned
GROUP BY Restaurant, Cuisine
ORDER BY conversion_rate_pct DESC;


-- ============================================================
-- SECTION G : Restaurant Health Scorecard
-- ============================================================
-- Composite score: Conversion (40%) + Avg Rating (30%) + % Positive Reviews (30%)
-- Mirrors ShopEasy's Product Health Scorecard logic exactly

DROP TABLE IF EXISTS restaurant_health_scorecard;

CREATE TABLE restaurant_health_scorecard AS
WITH conv AS (
    SELECT
        Restaurant,
        ROUND(
            100.0 * SUM(CASE WHEN Action = 'PURCHASED' THEN 1 ELSE 0 END)
            / NULLIF(COUNT(DISTINCT CustomerID), 0), 2
        ) AS conversion_rate
    FROM order_journey_cleaned
    GROUP BY Restaurant
),
sent AS (
    SELECT
        Restaurant,
        ROUND(AVG(CAST(Rating AS FLOAT)), 2) AS avg_rating,
        ROUND(
            100.0 * SUM(CASE WHEN Rating >= 4 THEN 1 ELSE 0 END)
            / NULLIF(COUNT(*), 0), 2
        ) AS pct_positive
    FROM customer_reviews_cleaned
    GROUP BY Restaurant
),
scored AS (
    SELECT
        c.Restaurant,
        c.conversion_rate,
        s.avg_rating,
        s.pct_positive,
        -- Normalise each metric 0–100, then weight
        ROUND(
            (c.conversion_rate / 20.0 * 100 * 0.40)   -- 20% conv = full score
          + (s.avg_rating      / 5.0  * 100 * 0.30)   -- 5.0 rating = full score
          + (s.pct_positive           / 1.0 * 0.30),  -- 100% pos = full score
        2) AS health_score
    FROM conv c
    JOIN sent s ON c.Restaurant = s.Restaurant
)
SELECT
    Restaurant,
    conversion_rate,
    avg_rating,
    pct_positive,
    health_score,
    CASE
        WHEN health_score >= 65 THEN '🟢 Healthy'
        WHEN health_score >= 45 THEN '🟡 Needs Attention'
        ELSE                         '🔴 At Risk'
    END AS health_status
FROM scored
ORDER BY health_score DESC;

-- Preview scorecard
SELECT * FROM restaurant_health_scorecard;


-- ============================================================
-- SECTION H : Engagement Trend by Quarter
-- ============================================================

DROP VIEW IF EXISTS vw_engagement_quarterly;

CREATE VIEW vw_engagement_quarterly AS
SELECT
    Quarter,
    ContentType,
    SUM(Impressions)  AS total_impressions,
    SUM(Clicks)       AS total_clicks,
    SUM(Saves)        AS total_saves,
    ROUND(100.0 * SUM(Clicks) / NULLIF(SUM(Impressions), 0), 2) AS ctr_pct
FROM engagement_data_cleaned
GROUP BY Quarter, ContentType
ORDER BY Quarter, ContentType;


-- ============================================================
-- FINAL DATA QUALITY SUMMARY
-- ============================================================
/*
Table                     | Raw    | Cleaned | Change
--------------------------|--------|---------|---------------------------
order_journey_cleaned     | 15,244 | ~15,159 | −85 logical duplicates
customer_reviews_cleaned  | 1,400  | 1,400   | Structural cleaning only
engagement_data_cleaned   | 4,800  | 4,800   | Casing + column split
dim_calendar              | —      | 1,096   | Generated from scratch

Stage casing fixed    : ~40 rows UPPER(Stage)
Duration NULLs        : Preserved — all belong to Drop-off rows
ReviewText whitespace : TRIM() + REPLACE() applied
ContentType variants  : Standardised to 4 canonical values
Combined column split : Impressions-Clicks separated into 2 INT columns
*/

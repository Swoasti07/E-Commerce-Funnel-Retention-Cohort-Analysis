USE ECommerceAnalysis;
GO

-- =====================================================
-- 1. CHECK MISSING VALUES IN THE EVENTS TABLE
-- =====================================================

-- Count NULL values in important Events columns.
SELECT
    COUNT_BIG(*) AS total_records,

    SUM(CASE WHEN timestamp IS NULL
        THEN 1 ELSE 0 END) AS missing_timestamp,

    SUM(CASE WHEN visitorid IS NULL
        THEN 1 ELSE 0 END) AS missing_visitorid,

    SUM(CASE WHEN event IS NULL
        THEN 1 ELSE 0 END) AS missing_event,

    SUM(CASE WHEN itemid IS NULL
        THEN 1 ELSE 0 END) AS missing_itemid,

    SUM(CASE WHEN transactionid IS NULL
        THEN 1 ELSE 0 END) AS missing_transactionid,

    SUM(CASE WHEN event_datetime IS NULL
        THEN 1 ELSE 0 END) AS missing_event_datetime

FROM dbo.Events;


-- =====================================================
-- 2. CHECK DUPLICATE EVENT RECORDS
-- =====================================================

-- Identify duplicate records using all original event
-- columns, excluding the automatically generated event_id.

SELECT
    timestamp,
    visitorid,
    event,
    itemid,
    transactionid,
    event_datetime,
    event_date,
    event_year,
    event_month,
    event_day,
    event_year_month,
    event_hour,
    event_day_name,
    event_weekday,

    COUNT_BIG(*) AS duplicate_count

FROM dbo.Events

GROUP BY
    timestamp,
    visitorid,
    event,
    itemid,
    transactionid,
    event_datetime,
    event_date,
    event_year,
    event_month,
    event_day,
    event_year_month,
    event_hour,
    event_day_name,
    event_weekday

HAVING COUNT_BIG(*) > 1;


-- =====================================================
-- 3. VALIDATE EVENT TYPES AND THEIR RECORD COUNTS
-- =====================================================

-- Count records for each event type.
SELECT
    event,
    COUNT_BIG(*) AS total_events
FROM dbo.Events
GROUP BY event
ORDER BY total_events DESC;


-- =====================================================
-- 4. CHECK TRANSACTION ID CONSISTENCY
-- =====================================================

-- Compare transaction events and non-transaction events
-- based on whether transactionid is NULL or NOT NULL.

SELECT
    event,
    COUNT_BIG(*) AS total_records,

    SUM(CASE
        WHEN transactionid IS NOT NULL
        THEN 1 ELSE 0
    END) AS records_with_transactionid,

    SUM(CASE
        WHEN transactionid IS NULL
        THEN 1 ELSE 0
    END) AS records_without_transactionid

FROM dbo.Events
GROUP BY event
ORDER BY event;

-- =====================================================
-- 5. COUNT UNIQUE TRANSACTION IDs
-- =====================================================

-- Compare the number of transaction event records
-- with the number of distinct transaction IDs.

SELECT
    COUNT_BIG(*) AS total_transaction_events,

    COUNT(DISTINCT transactionid)
        AS unique_transaction_ids,

    COUNT_BIG(*) - COUNT(DISTINCT transactionid)
        AS additional_records_from_repeated_ids

FROM dbo.Events
WHERE event = 'transaction';


-- =====================================================
-- 6. ANALYZE TRANSACTION RECORD FREQUENCY
-- =====================================================

-- First, count the number of event records for each
-- unique transaction ID.

WITH TransactionFrequency AS
(
    SELECT
        transactionid,
        COUNT_BIG(*) AS record_count
    FROM dbo.Events
    WHERE event = 'transaction'
    GROUP BY transactionid
)

-- Classify transaction IDs based on their record frequency.
SELECT
    COUNT_BIG(*) AS total_unique_transactions,

    SUM(CASE
        WHEN record_count = 1 THEN 1
        ELSE 0
    END) AS transactions_with_one_record,

    SUM(CASE
        WHEN record_count > 1 THEN 1
        ELSE 0
    END) AS transactions_with_multiple_records,

    MAX(record_count) AS maximum_records_per_transaction

FROM TransactionFrequency;



-- =====================================================
-- 7. VALIDATE DERIVED DATE AND TIME COLUMNS
-- =====================================================

-- Set Monday as the first day of the week.
-- This makes DATEPART(WEEKDAY) - 1 consistent
-- with Python's weekday convention (Monday = 0).

SET DATEFIRST 1;

-- Compare the stored date and time features
-- against the original event_datetime column.

SELECT
    COUNT_BIG(*) AS total_records,

    SUM(CASE
        WHEN event_date <> CAST(event_datetime AS DATE)
        THEN 1 ELSE 0
    END) AS date_mismatches,

    SUM(CASE
        WHEN event_year <> YEAR(event_datetime)
        THEN 1 ELSE 0
    END) AS year_mismatches,

    SUM(CASE
        WHEN event_month <> MONTH(event_datetime)
        THEN 1 ELSE 0
    END) AS month_mismatches,

    SUM(CASE
        WHEN event_day <> DAY(event_datetime)
        THEN 1 ELSE 0
    END) AS day_mismatches,

    SUM(CASE
        WHEN event_year_month <>
             CONVERT(CHAR(7), event_datetime, 126)
        THEN 1 ELSE 0
    END) AS year_month_mismatches,

    SUM(CASE
        WHEN event_hour <> DATEPART(HOUR, event_datetime)
        THEN 1 ELSE 0
    END) AS hour_mismatches,

    SUM(CASE
        WHEN event_weekday <> DATEPART(WEEKDAY, event_datetime) - 1
        THEN 1 ELSE 0
    END) AS weekday_mismatches

FROM dbo.Events;


-- =====================================================
-- 8. VALIDATE UNIX TIMESTAMP AGAINST EVENT_DATETIME
-- =====================================================

-- Convert Unix timestamps from milliseconds into
-- SQL datetime2 values and compare them with event_datetime.

SELECT
    COUNT_BIG(*) AS total_records,

    SUM(CASE
        WHEN event_datetime <>
            DATEADD(
                MILLISECOND,
                CONVERT(INT, timestamp % 1000),
                DATEADD(
                    SECOND,
                    CONVERT(INT, timestamp / 1000),
                    CAST('19700101' AS DATETIME2(6))
                )
            )
        THEN 1
        ELSE 0
    END) AS timestamp_mismatches

FROM dbo.Events;


-- =====================================================
-- 9. CHECK INVALID OR NON-POSITIVE IDENTIFIERS
-- =====================================================

-- Check whether visitor IDs, item IDs, and transaction IDs
-- contain zero or negative values.

SELECT
    COUNT_BIG(*) AS total_records,

    SUM(CASE
        WHEN visitorid <= 0 THEN 1
        ELSE 0
    END) AS invalid_visitorid,

    SUM(CASE
        WHEN itemid <= 0 THEN 1
        ELSE 0
    END) AS invalid_itemid,

    SUM(CASE
        WHEN transactionid <= 0 THEN 1
        ELSE 0
    END) AS invalid_transactionid

FROM dbo.Events;


-- =====================================================
-- 10. INVESTIGATE NON-POSITIVE IDENTIFIERS
-- =====================================================

-- Display records containing zero or negative visitor IDs
-- or non-positive transaction IDs.

SELECT
    event_id,
    timestamp,
    visitorid,
    event,
    itemid,
    transactionid,
    event_datetime

FROM dbo.Events

WHERE
    visitorid <= 0
    OR transactionid <= 0

ORDER BY event_datetime;


-- =====================================================
-- 11. VERIFY ZERO-VALUED IDENTIFIERS IN EVENTS STAGING
-- =====================================================

-- Check whether zero-valued identifiers were already
-- present in the imported staging data.

SELECT
    SUM(CASE
        WHEN TRY_CONVERT(BIGINT, visitorid) = 0
        THEN 1 ELSE 0
    END) AS zero_visitorid_records,

    SUM(CASE
        WHEN TRY_CONVERT(BIGINT, visitorid) < 0
        THEN 1 ELSE 0
    END) AS negative_visitorid_records,

    SUM(CASE
        WHEN TRY_CONVERT(BIGINT, transactionid) = 0
        THEN 1 ELSE 0
    END) AS zero_transactionid_records,

    SUM(CASE
        WHEN TRY_CONVERT(BIGINT, transactionid) < 0
        THEN 1 ELSE 0
    END) AS negative_transactionid_records

FROM dbo.Events_Staging;


-- =====================================================
-- 12. DISTINGUISH EMPTY, ZERO AND NEGATIVE TRANSACTION IDs
-- =====================================================

-- Empty strings must be converted to NULL before
-- checking whether the transaction ID is actually zero.

SELECT
    COUNT_BIG(*) AS total_records,

    SUM(CASE
        WHEN transactionid IS NULL
          OR LTRIM(RTRIM(transactionid)) = ''
        THEN 1 ELSE 0
    END) AS empty_transactionid_records,

    SUM(CASE
        WHEN TRY_CONVERT(
            BIGINT,
            NULLIF(LTRIM(RTRIM(transactionid)), '')
        ) = 0
        THEN 1 ELSE 0
    END) AS actual_zero_transactionid_records,

    SUM(CASE
        WHEN TRY_CONVERT(
            BIGINT,
            NULLIF(LTRIM(RTRIM(transactionid)), '')
        ) < 0
        THEN 1 ELSE 0
    END) AS negative_transactionid_records

FROM dbo.Events_Staging;


-- =====================================================
-- 13. CHECK EVENTS DATE RANGE
-- =====================================================

-- Identify the earliest and latest recorded events.
-- Also calculate the total number of distinct event dates.

SELECT
    MIN(event_datetime) AS earliest_event,
    MAX(event_datetime) AS latest_event,
    COUNT(DISTINCT event_date) AS distinct_event_dates,
    COUNT_BIG(*) AS total_records

FROM dbo.Events;


-- =====================================================
-- 14. ANALYZE VISITOR ACTIVITY
-- =====================================================

-- Calculate the number of unique visitors and
-- the average number of event records per visitor.

SELECT
    COUNT(DISTINCT visitorid) AS unique_visitors,

    COUNT_BIG(*) AS total_event_records,

    CAST(
        COUNT_BIG(*) * 1.0 /
        COUNT(DISTINCT visitorid)
        AS DECIMAL(12,2)
    ) AS average_events_per_visitor

FROM dbo.Events;



-- =====================================================
-- 15. ANALYZE VISITOR EVENT FREQUENCY
-- =====================================================

-- First, calculate the total event records for each visitor.
WITH VisitorActivity AS
(
    SELECT
        visitorid,
        COUNT_BIG(*) AS total_events
    FROM dbo.Events
    GROUP BY visitorid
)

-- Classify visitors according to their event frequency.
SELECT
    COUNT_BIG(*) AS total_visitors,

    SUM(CASE
        WHEN total_events = 1 THEN 1
        ELSE 0
    END) AS visitors_with_one_event,

    SUM(CASE
        WHEN total_events > 1 THEN 1
        ELSE 0
    END) AS visitors_with_multiple_events,

    MAX(total_events) AS maximum_events_by_one_visitor

FROM VisitorActivity;


-- =====================================================
-- 16. IDENTIFY THE MOST ACTIVE VISITORS
-- =====================================================

-- Rank visitors according to their total number of
-- recorded event interactions.

SELECT TOP 10
    visitorid,
    COUNT_BIG(*) AS total_events,

    SUM(CASE WHEN event = 'view'
        THEN 1 ELSE 0 END) AS view_events,

    SUM(CASE WHEN event = 'addtocart'
        THEN 1 ELSE 0 END) AS addtocart_events,

    SUM(CASE WHEN event = 'transaction'
        THEN 1 ELSE 0 END) AS transaction_events

FROM dbo.Events

GROUP BY visitorid

ORDER BY total_events DESC;


-- =====================================================
-- 17. INVESTIGATE THE MOST ACTIVE VISITOR
-- =====================================================

-- Examine the activity period and product interactions
-- of the visitor with the highest number of event records.

SELECT
    visitorid,

    COUNT_BIG(*) AS total_events,

    COUNT(DISTINCT itemid) AS unique_products_interacted,

    COUNT(DISTINCT event_date) AS active_days,

    COUNT(DISTINCT transactionid) AS unique_transactions,

    MIN(event_datetime) AS first_activity,

    MAX(event_datetime) AS last_activity

FROM dbo.Events

WHERE visitorid = 1150086

GROUP BY visitorid;



-- =====================================================
-- 18. DISTRIBUTION OF VISITOR ACTIVITY
-- =====================================================

-- Calculate the total number of events generated
-- by each visitor.
WITH VisitorActivity AS
(
    SELECT
        visitorid,
        COUNT_BIG(*) AS total_events
    FROM dbo.Events
    GROUP BY visitorid
)

-- Classify visitors into activity groups.
SELECT
    CASE
        WHEN total_events = 1 THEN '1 event'
        WHEN total_events BETWEEN 2 AND 5 THEN '2-5 events'
        WHEN total_events BETWEEN 6 AND 10 THEN '6-10 events'
        WHEN total_events BETWEEN 11 AND 50 THEN '11-50 events'
        WHEN total_events BETWEEN 51 AND 100 THEN '51-100 events'
        WHEN total_events BETWEEN 101 AND 500 THEN '101-500 events'
        ELSE 'More than 500 events'
    END AS activity_group,

    COUNT_BIG(*) AS number_of_visitors,

    CAST(
        COUNT_BIG(*) * 100.0 /
        SUM(COUNT_BIG(*)) OVER ()
        AS DECIMAL(6,2)
    ) AS visitor_percentage

FROM VisitorActivity

GROUP BY
    CASE
        WHEN total_events = 1 THEN '1 event'
        WHEN total_events BETWEEN 2 AND 5 THEN '2-5 events'
        WHEN total_events BETWEEN 6 AND 10 THEN '6-10 events'
        WHEN total_events BETWEEN 11 AND 50 THEN '11-50 events'
        WHEN total_events BETWEEN 51 AND 100 THEN '51-100 events'
        WHEN total_events BETWEEN 101 AND 500 THEN '101-500 events'
        ELSE 'More than 500 events'
    END

ORDER BY
    MIN(total_events);



-- =====================================================
-- 19. EVENT DISTRIBUTION AMONG HIGHLY ACTIVE VISITORS
-- =====================================================

-- Identify visitors who generated more than 500 events.
WITH HighActivityVisitors AS
(
    SELECT
        visitorid
    FROM dbo.Events
    GROUP BY visitorid
    HAVING COUNT_BIG(*) > 500
)

-- Examine the event types generated by these visitors.
SELECT
    e.event,

    COUNT_BIG(*) AS total_event_records,

    COUNT(DISTINCT e.visitorid) AS unique_visitors,

    CAST(
        COUNT_BIG(*) * 100.0 /
        SUM(COUNT_BIG(*)) OVER ()
        AS DECIMAL(6,2)
    ) AS event_percentage

FROM dbo.Events AS e

INNER JOIN HighActivityVisitors AS h
    ON e.visitorid = h.visitorid

GROUP BY e.event
ORDER BY total_event_records DESC;
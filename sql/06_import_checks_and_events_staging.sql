USE ECommerceAnalysis;
GO

SELECT
    'CategoryTree_Staging' AS TableName,
    COUNT(*) AS TotalRows
FROM dbo.CategoryTree_Staging

UNION ALL

SELECT
    'CategoryTree' AS TableName,
    COUNT(*) AS TotalRows
FROM dbo.CategoryTree;
GO


-- Rows in staging but not in the final table
SELECT COUNT(*) AS StagingOnlyRows
FROM (
    SELECT categoryid, parentid
    FROM dbo.CategoryTree_Staging

    EXCEPT

    SELECT categoryid, parentid
    FROM dbo.CategoryTree
) AS A;

-- Rows in the final table but not in staging
SELECT COUNT(*) AS FinalOnlyRows
FROM (
    SELECT categoryid, parentid
    FROM dbo.CategoryTree

    EXCEPT

    SELECT categoryid, parentid
    FROM dbo.CategoryTree_Staging
) AS B;
GO


SELECT
    s.categoryid,
    s.parentid AS StagingParentID,
    f.parentid AS FinalParentID
FROM dbo.CategoryTree_Staging AS s
INNER JOIN dbo.CategoryTree AS f
    ON TRY_CONVERT(INT, s.categoryid) = f.categoryid
WHERE
    (
        NULLIF(LTRIM(RTRIM(s.parentid)), '') IS NULL
        AND f.parentid IS NOT NULL
    )
    OR
    (
        NULLIF(LTRIM(RTRIM(s.parentid)), '') IS NOT NULL
        AND f.parentid IS NULL
    )
    OR
    (
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(s.parentid)), ''))
        <> f.parentid
    )
ORDER BY s.categoryid;
GO


-- Compare CategoryTree_Staging and CategoryTree.
-- A FULL OUTER JOIN ensures that category IDs missing
-- from either table are also included in the comparison.

SELECT
    s.categoryid AS StagingCategoryID,
    f.categoryid AS FinalCategoryID,
    s.parentid AS StagingParentID,
    f.parentid AS FinalParentID,

    -- Identify the type of difference between the tables.
    CASE
        WHEN s.categoryid IS NULL
            THEN 'Missing from Staging'

        WHEN f.categoryid IS NULL
            THEN 'Missing from Final Table'

        WHEN TRY_CONVERT(
            INT,
            NULLIF(LTRIM(RTRIM(s.parentid)), '')
        ) = f.parentid
          OR (
              TRY_CONVERT(
                  INT,
                  NULLIF(LTRIM(RTRIM(s.parentid)), '')
              ) IS NULL
              AND f.parentid IS NULL
          )
            THEN 'Matching Row'

        ELSE 'ParentID Mismatch'
    END AS ComparisonResult

FROM dbo.CategoryTree_Staging AS s

FULL OUTER JOIN dbo.CategoryTree AS f
    ON TRY_CONVERT(INT, s.categoryid) = f.categoryid

-- Display only rows that are missing or have different parent IDs.
WHERE
    s.categoryid IS NULL
    OR f.categoryid IS NULL
    OR (
        TRY_CONVERT(
            INT,
            NULLIF(LTRIM(RTRIM(s.parentid)), '')
        ) <> f.parentid
        OR (
            TRY_CONVERT(
                INT,
                NULLIF(LTRIM(RTRIM(s.parentid)), '')
            ) IS NULL
            AND f.parentid IS NOT NULL
        )
        OR (
            TRY_CONVERT(
                INT,
                NULLIF(LTRIM(RTRIM(s.parentid)), '')
            ) IS NOT NULL
            AND f.parentid IS NULL
        )
    )

ORDER BY
    COALESCE(
        TRY_CONVERT(INT, s.categoryid),
        f.categoryid
    );
GO



-- Normalize both tables to the same data types before comparing.
-- Convert blank parent IDs to NULL so that they are treated consistently.

WITH StagingNormalized AS
(
    SELECT
        TRY_CONVERT(INT, categoryid) AS categoryid,
        TRY_CONVERT(
            INT,
            NULLIF(LTRIM(RTRIM(parentid)), '')
        ) AS parentid
    FROM dbo.CategoryTree_Staging
),
FinalNormalized AS
(
    SELECT
        categoryid,
        parentid
    FROM dbo.CategoryTree
)

-- Count rows present only in the staging table.
SELECT
    'Staging Only' AS DifferenceType,
    COUNT(*) AS DifferenceCount
FROM
(
    SELECT categoryid, parentid
    FROM StagingNormalized

    EXCEPT

    SELECT categoryid, parentid
    FROM FinalNormalized
) AS A

UNION ALL

-- Count rows present only in the final table.
SELECT
    'Final Only' AS DifferenceType,
    COUNT(*) AS DifferenceCount
FROM
(
    SELECT categoryid, parentid
    FROM FinalNormalized

    EXCEPT

    SELECT categoryid, parentid
    FROM StagingNormalized
) AS B;
GO


-- Check the number of records currently present in the Events table.
-- This prevents accidentally importing duplicate event records.

SELECT
    COUNT_BIG(*) AS TotalEvents
FROM dbo.Events;
GO



IF OBJECT_ID('dbo.Events_Staging', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Events_Staging
    (
        [timestamp] NVARCHAR(100),
        visitorid NVARCHAR(100),
        [event] NVARCHAR(100),
        itemid NVARCHAR(100),
        transactionid NVARCHAR(100),
        event_datetime NVARCHAR(100),
        event_date NVARCHAR(100),
        event_year NVARCHAR(100),
        event_month NVARCHAR(100),
        event_day NVARCHAR(100),
        event_year_month NVARCHAR(100),
        event_hour NVARCHAR(100),
        event_day_name NVARCHAR(100),
        event_weekday NVARCHAR(100)
    );
END;
GO

SELECT TOP 5 *
FROM dbo.Events_Staging;
GO


-- Check the total number of records imported into Events.
SELECT COUNT_BIG(*) AS total_events
FROM dbo.Events;
GO

-- Display the first 10 imported records.
SELECT TOP 10 *
FROM dbo.Events
ORDER BY event_id;
GO


-- Check which SQL Server instance and database are currently selected.
SELECT
    @@SERVERNAME AS server_name,
    DB_NAME() AS current_database;
GO

-- Check whether the Events table exists and how many rows it contains.
SELECT
    DB_NAME() AS database_name,
    OBJECT_SCHEMA_NAME(object_id) AS schema_name,
    name AS table_name
FROM sys.tables
WHERE name = 'Events';
GO

-- Count records in the intended Events table.
USE ECommerceAnalysis;
GO

SELECT COUNT_BIG(*) AS total_events
FROM dbo.Events;
GO

-- Check whether the import created a differently named table.
SELECT
    name AS table_name
FROM sys.tables
WHERE name LIKE '%event%';
GO



USE ECommerceAnalysis;
GO

-- Check how many records are present in the staging table.
SELECT COUNT_BIG(*) AS staging_events_count
FROM dbo.Events_Staging;
GO

-- Inspect the first 10 records in the staging table.
SELECT TOP 10 *
FROM dbo.Events_Staging;
GO



USE ECommerceAnalysis;
GO

-- Inspect the existing Events_Staging table structure.
EXEC sp_help 'dbo.Events_Staging';
GO

-- Verify the total number of rows imported into Events_Staging.
SELECT COUNT_BIG(*) AS staging_events_count
FROM dbo.Events_Staging;

USE ECommerceAnalysis;
GO

-- Check whether any staging values cannot be converted
-- into the data types required by the final Events table.

SELECT
    COUNT_BIG(*) AS total_rows,

    SUM(CASE WHEN TRY_CONVERT(BIGINT, timestamp) IS NULL
        THEN 1 ELSE 0 END) AS invalid_timestamp,

    SUM(CASE WHEN TRY_CONVERT(BIGINT, visitorid) IS NULL
        THEN 1 ELSE 0 END) AS invalid_visitorid,

    SUM(CASE WHEN TRY_CONVERT(INT, itemid) IS NULL
        THEN 1 ELSE 0 END) AS invalid_itemid,

    SUM(CASE
        WHEN NULLIF(LTRIM(RTRIM(transactionid)), '') IS NOT NULL
         AND TRY_CONVERT(BIGINT, transactionid) IS NULL
        THEN 1 ELSE 0
    END) AS invalid_transactionid,

    SUM(CASE
        WHEN TRY_CONVERT(DATETIME2(6), event_datetime, 121) IS NULL
        THEN 1 ELSE 0
    END) AS invalid_event_datetime,

    SUM(CASE
        WHEN TRY_CONVERT(DATE, event_date, 23) IS NULL
        THEN 1 ELSE 0
    END) AS invalid_event_date,

    SUM(CASE WHEN TRY_CONVERT(SMALLINT, event_year) IS NULL
        THEN 1 ELSE 0 END) AS invalid_event_year,

    SUM(CASE WHEN TRY_CONVERT(TINYINT, event_month) IS NULL
        THEN 1 ELSE 0 END) AS invalid_event_month,

    SUM(CASE WHEN TRY_CONVERT(TINYINT, event_day) IS NULL
        THEN 1 ELSE 0 END) AS invalid_event_day,

    SUM(CASE WHEN TRY_CONVERT(TINYINT, event_hour) IS NULL
        THEN 1 ELSE 0 END) AS invalid_event_hour,

    SUM(CASE WHEN TRY_CONVERT(TINYINT, event_weekday) IS NULL
        THEN 1 ELSE 0 END) AS invalid_event_weekday

FROM dbo.Events_Staging;




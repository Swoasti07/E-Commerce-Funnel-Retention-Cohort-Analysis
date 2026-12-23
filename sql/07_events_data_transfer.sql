USE ECommerceAnalysis;
GO

-- Transfer validated records from Events_Staging
-- into the final Events table.

BEGIN TRY
    BEGIN TRANSACTION;

    -- Prevent accidental duplicate insertion.
    IF EXISTS (SELECT 1 FROM dbo.Events)
    BEGIN
        ;THROW 50001, 'Events table is not empty. Insert cancelled.', 1;
    END;

    INSERT INTO dbo.Events
    (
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
    )
    SELECT
        TRY_CONVERT(BIGINT, timestamp),
        TRY_CONVERT(BIGINT, visitorid),
        event,
        TRY_CONVERT(INT, itemid),
        TRY_CONVERT(BIGINT, NULLIF(LTRIM(RTRIM(transactionid)), '')),
        TRY_CONVERT(DATETIME2(6), event_datetime, 121),
        TRY_CONVERT(DATE, event_date, 23),
        TRY_CONVERT(SMALLINT, event_year),
        TRY_CONVERT(TINYINT, event_month),
        TRY_CONVERT(TINYINT, event_day),
        event_year_month,
        TRY_CONVERT(TINYINT, event_hour),
        event_day_name,
        TRY_CONVERT(TINYINT, event_weekday)
    FROM dbo.Events_Staging;

    COMMIT TRANSACTION;

    PRINT 'Events data transferred successfully!';

END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO



-- Verify the total number of records in the final Events table.
SELECT COUNT_BIG(*) AS total_events
FROM dbo.Events;

-- Verify that SQL Server generated unique event IDs.
SELECT
    COUNT_BIG(*) AS total_rows,
    COUNT_BIG(DISTINCT event_id) AS unique_event_ids,
    MIN(event_id) AS first_event_id,
    MAX(event_id) AS last_event_id
FROM dbo.Events;

-- Check the distribution of event types.
SELECT
    event,
    COUNT_BIG(*) AS event_count
FROM dbo.Events
GROUP BY event
ORDER BY event_count DESC;
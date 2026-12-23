USE ECommerceAnalysis;
GO

-- Check whether all staging values can fit into
-- the data types and column lengths of the final table.

SELECT
    COUNT_BIG(*) AS total_rows,

    SUM(CASE
        WHEN TRY_CONVERT(BIGINT, timestamp) IS NULL
        THEN 1 ELSE 0
    END) AS invalid_timestamp,

    SUM(CASE
        WHEN TRY_CONVERT(INT, itemid) IS NULL
        THEN 1 ELSE 0
    END) AS invalid_itemid,

    SUM(CASE
        WHEN LEN(property) > 10
        THEN 1 ELSE 0
    END) AS property_too_long,

    SUM(CASE
        WHEN LEN(value) > 500
        THEN 1 ELSE 0
    END) AS value_too_long

FROM dbo.ItemProperties_Staging;


-- Check the current number of records in the final ItemProperties table.
SELECT COUNT_BIG(*) AS final_table_count
FROM dbo.ItemProperties;


-- Transfer validated records from ItemProperties_Staging
-- into the final ItemProperties table.
-- SQL Server automatically generates property_record_id.

BEGIN TRY
    BEGIN TRANSACTION;

    -- Prevent accidental duplicate insertion.
    IF EXISTS (
        SELECT 1
        FROM dbo.ItemProperties
    )
    BEGIN
        ;THROW 50002,
        'ItemProperties is not empty. Insert cancelled.',
        1;
    END;

    INSERT INTO dbo.ItemProperties
    (
        timestamp,
        itemid,
        property,
        value
    )
    SELECT
        TRY_CONVERT(BIGINT, timestamp),
        TRY_CONVERT(INT, itemid),
        property,
        value
    FROM dbo.ItemProperties_Staging;

    COMMIT TRANSACTION;

    PRINT 'ItemProperties data transferred successfully!';
END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO


-- Verify the final ItemProperties table after data transfer.
SELECT
    COUNT_BIG(*) AS total_records,
    COUNT(DISTINCT itemid) AS unique_products,
    COUNT(DISTINCT property) AS unique_properties,
    COUNT(DISTINCT property_record_id) AS unique_record_ids
FROM dbo.ItemProperties;


-- List all user tables and their approximate row counts.
SELECT
    t.name AS table_name,
    SUM(p.rows) AS total_rows
FROM sys.tables AS t
INNER JOIN sys.partitions AS p
    ON t.object_id = p.object_id
WHERE p.index_id IN (0, 1)
GROUP BY t.name
ORDER BY t.name;
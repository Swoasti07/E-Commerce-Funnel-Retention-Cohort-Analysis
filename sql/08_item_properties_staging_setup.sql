
USE ECommerceAnalysis;
GO

-- Create a staging table to temporarily store
-- all four ItemProperties CSV columns as text.

IF OBJECT_ID('dbo.ItemProperties_Staging', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ItemProperties_Staging
    (
        timestamp NVARCHAR(200) NULL,
        itemid NVARCHAR(200) NULL,
        property NVARCHAR(200) NULL,
        value NVARCHAR(500) NULL
    );

    PRINT 'ItemProperties_Staging table created successfully!';
END
ELSE
BEGIN
    PRINT 'ItemProperties_Staging already exists. No changes made.';
END;
GO


-- Verify the structure of the newly created staging table.
EXEC sp_help 'dbo.ItemProperties_Staging';


-- Verify the number of records imported into ItemProperties_Staging.
SELECT COUNT_BIG(*) AS staging_item_properties_count
FROM dbo.ItemProperties_Staging;
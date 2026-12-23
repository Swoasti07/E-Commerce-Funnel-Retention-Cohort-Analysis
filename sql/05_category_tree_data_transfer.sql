USE ECommerceAnalysis;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    -- Prevent accidental duplicate imports
    IF EXISTS (SELECT 1 FROM dbo.CategoryTree)
    BEGIN
        ;THROW 50001, 'CategoryTree is not empty. Insert cancelled.', 1;
    END;

    -- Transfer and convert staging data
    INSERT INTO dbo.CategoryTree (categoryid, parentid)
    SELECT
        TRY_CONVERT(INT, categoryid),
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(parentid)), ''))
    FROM dbo.CategoryTree_Staging;

    COMMIT TRANSACTION;

    PRINT 'Category tree imported successfully!';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO

SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT categoryid) AS UniqueCategoryIDs,
    SUM(CASE WHEN parentid IS NULL THEN 1 ELSE 0 END) AS MissingParentIDs
FROM dbo.CategoryTree;
GO

USE ECommerceAnalysis;
GO

EXEC sp_help 'dbo.Events';
GO


USE ECommerceAnalysis;
GO

SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    NUMERIC_PRECISION,
    NUMERIC_SCALE,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Events'
ORDER BY ORDINAL_POSITION;
GO
USE ECommerceAnalysis;
GO

SELECT COUNT(*) AS TotalRows
FROM dbo.CategoryTree_Staging;

SELECT COUNT(*) AS MissingParentIDs
FROM dbo.CategoryTree_Staging
WHERE parentid IS NULL OR LTRIM(RTRIM(parentid)) = '';

SELECT
    COUNT(*) AS TotalRows,
    COUNT(DISTINCT categoryid) AS UniqueCategoryIDs
FROM dbo.CategoryTree_Staging;

SELECT COUNT(*) AS InvalidCategoryIDs
FROM dbo.CategoryTree_Staging
WHERE TRY_CONVERT(INT, categoryid) IS NULL;

SELECT COUNT(*) AS InvalidParentIDs
FROM dbo.CategoryTree_Staging
WHERE NULLIF(LTRIM(RTRIM(parentid)), '') IS NOT NULL
  AND TRY_CONVERT(INT, parentid) IS NULL;
GO
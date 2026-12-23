SELECT COUNT(*) AS CurrentCategoryRows
FROM dbo.CategoryTree;


USE ECommerceAnalysis;
GO

CREATE TABLE dbo.CategoryTree_Staging
(
    categoryid NVARCHAR(50) NULL,
    parentid NVARCHAR(50) NULL
);
GO

SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_NAME = 'CategoryTree_Staging';
GO
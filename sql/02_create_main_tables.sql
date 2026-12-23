USE ECommerceAnalysis;
GO

-- 1. Events table
CREATE TABLE dbo.Events
(
    event_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    [timestamp] BIGINT NOT NULL,
    visitorid BIGINT NOT NULL,
    [event] NVARCHAR(20) NOT NULL,
    itemid INT NOT NULL,
    transactionid BIGINT NULL,
    event_datetime DATETIME2(6) NOT NULL,
    event_date DATE NOT NULL,
    event_year SMALLINT NOT NULL,
    event_month TINYINT NOT NULL,
    event_day TINYINT NOT NULL,
    event_year_month CHAR(7) NOT NULL,
    event_hour TINYINT NOT NULL,
    event_day_name NVARCHAR(9) NOT NULL,
    event_weekday TINYINT NOT NULL
);
GO

-- 2. CategoryTree table
CREATE TABLE dbo.CategoryTree
(
    categoryid INT PRIMARY KEY,
    parentid INT NULL,

    CONSTRAINT FK_CategoryTree_Parent
        FOREIGN KEY (parentid)
        REFERENCES dbo.CategoryTree(categoryid)
);
GO

-- 3. ItemProperties table
CREATE TABLE dbo.ItemProperties
(
    property_record_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    [timestamp] BIGINT NOT NULL,
    itemid INT NOT NULL,
    [property] NVARCHAR(10) NOT NULL,
    [value] NVARCHAR(500) NOT NULL
);
GO

SELECT
    TABLE_NAME,
    TABLE_TYPE
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;
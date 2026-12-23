IF DB_ID('ECommerceAnalysis') IS NULL
BEGIN
    CREATE DATABASE ECommerceAnalysis;
END;
GO

USE ECommerceAnalysis;
GO

SELECT
    @@SERVERNAME AS ServerName,
    DB_NAME() AS CurrentDatabase,
    @@VERSION AS SQLServerVersion;
GO
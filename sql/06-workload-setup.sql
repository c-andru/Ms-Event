-- Lab 06: create a table with about 1 million rows and no supporting index.
-- Run against sqldb-adventureworks. Takes 1-2 minutes.
SET NOCOUNT ON;

DROP TABLE IF EXISTS dbo.Orders;
CREATE TABLE dbo.Orders
(
    OrderID     int IDENTITY(1,1) NOT NULL CONSTRAINT PK_Orders PRIMARY KEY,
    CustomerID  int           NOT NULL,
    OrderDate   datetime2(0)  NOT NULL,
    Amount      decimal(10,2) NOT NULL,
    Notes       char(100)     NOT NULL
);

;WITH n AS (
    SELECT TOP (1000000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS rn
    FROM sys.all_objects AS a CROSS JOIN sys.all_objects AS b
)
INSERT INTO dbo.Orders WITH (TABLOCK) (CustomerID, OrderDate, Amount, Notes)
SELECT (rn % 20000) + 1,
       DATEADD(MINUTE, -CAST(rn AS int), SYSUTCDATETIME()),
       CAST((rn % 997) + 0.99 AS decimal(10,2)),
       'lab order'
FROM n;

SELECT COUNT(*) AS rows_loaded FROM dbo.Orders;

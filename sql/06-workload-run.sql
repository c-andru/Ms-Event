-- Lab 06: ad hoc workload. Run in three query windows at the same time.
-- Each query uses a literal value, so the optimizer compiles a new plan for
-- most executions, and each one scans dbo.Orders because there is no index on CustomerID.
-- Runs for about 10 minutes; cancel at any time.
SET NOCOUNT ON;
DECLARE @end datetime2 = DATEADD(MINUTE, 10, SYSUTCDATETIME()),
        @sql nvarchar(400), @n int;

WHILE SYSUTCDATETIME() < @end
BEGIN
    SET @n = ABS(CHECKSUM(NEWID())) % 20000 + 1;
    SET @sql = N'SELECT COUNT(*) AS orders, SUM(Amount) AS total, MAX(OrderDate) AS last_order '
             + N'FROM dbo.Orders WHERE CustomerID = ' + CAST(@n AS nvarchar(10)) + N';';
    EXEC (@sql);
END;

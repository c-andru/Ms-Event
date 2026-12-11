-- Lab 02: print the current service objective every 5 seconds.
-- Run against sqldb-adventureworks and watch the Messages tab.
-- Stops after 120 iterations (10 minutes) or when you cancel the query.
SET NOCOUNT ON;
DECLARE @i int = 0, @msg nvarchar(200);
WHILE @i < 120
BEGIN
    SET @msg = CONCAT(CONVERT(varchar(8), SYSUTCDATETIME(), 108), ' UTC  ',
                      CAST(DATABASEPROPERTYEX(DB_NAME(), 'ServiceObjective') AS nvarchar(50)));
    RAISERROR(@msg, 0, 1) WITH NOWAIT;
    WAITFOR DELAY '00:00:05';
    SET @i += 1;
END;

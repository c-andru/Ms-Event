-- Lab 06: diagnose the workload.
-- Run against sqldb-adventureworks while the workload is running.

------------------------------------------------------------------------
-- Top 10 queries by total CPU in the last hour (Query Store)
------------------------------------------------------------------------
SELECT TOP (10)
       q.query_hash,
       COUNT(DISTINCT q.query_id)                          AS query_variants,
       SUM(rs.count_executions)                            AS executions,
       CAST(SUM(rs.avg_cpu_time * rs.count_executions) / 1000.0 AS decimal(18,1)) AS total_cpu_ms,
       CAST(AVG(rs.avg_duration) / 1000.0 AS decimal(18,2)) AS avg_duration_ms,
       MAX(LEFT(qt.query_sql_text, 150))                   AS sample_text
FROM sys.query_store_query AS q
JOIN sys.query_store_query_text     AS qt ON qt.query_text_id = q.query_text_id
JOIN sys.query_store_plan           AS p  ON p.query_id = q.query_id
JOIN sys.query_store_runtime_stats  AS rs ON rs.plan_id = p.plan_id
JOIN sys.query_store_runtime_stats_interval AS i ON i.runtime_stats_interval_id = rs.runtime_stats_interval_id
WHERE i.start_time > DATEADD(HOUR, -1, SYSUTCDATETIME())
GROUP BY q.query_hash
ORDER BY total_cpu_ms DESC;
-- Note: query_variants shows how many separate query entries share one shape.
-- A high number points to non-parameterized (literal-value) queries.

------------------------------------------------------------------------
-- Missing index suggestions
------------------------------------------------------------------------
SELECT TOP (5)
       mid.statement                AS table_name,
       mid.equality_columns,
       mid.inequality_columns,
       mid.included_columns,
       migs.user_seeks,
       CAST(migs.avg_user_impact AS decimal(5,1)) AS avg_user_impact_pct
FROM sys.dm_db_missing_index_details     AS mid
JOIN sys.dm_db_missing_index_groups      AS mig  ON mig.index_handle = mid.index_handle
JOIN sys.dm_db_missing_index_group_stats AS migs ON migs.group_handle = mig.index_group_handle
ORDER BY migs.user_seeks * migs.avg_user_impact DESC;

------------------------------------------------------------------------
-- Current resource use (last ~15 seconds per row, most recent first)
------------------------------------------------------------------------
SELECT TOP (10) end_time, avg_cpu_percent, avg_data_io_percent, avg_log_write_percent
FROM sys.dm_db_resource_stats
ORDER BY end_time DESC;

# Lab 02: Scale and administer

**Duration:** 45 minutes
**Deck reference:** slide 6

In this lab you scale the database up and back down while watching the effect on a live connection. You then move it to the serverless compute tier and create an elastic pool for a group of smaller databases.

> **If your Cloud Shell session timed out or became inactive**, re-load your variables before running any commands below:
>
> ```bash
> cd ~ && [ -d azure-sql-hands-on-lab ] || git clone https://github.com/c-andru/Ms-Event.git azure-sql-hands-on-lab
> export SQL_PASSWORD='<your SQL password>'
> export CLIENT_IP=<your laptop IP>
> source ~/azure-sql-hands-on-lab/scripts/env.sh
> ```
>
> *(If your account belongs to multiple Azure subscriptions, run `az account set --subscription "<subscription-name>"` first.)*

## Part A: Scale compute up and down (15 min)

1. In **SSMS** (or `sqlcmd`), connect to **`sqldb-adventureworks`** (make sure the database dropdown says `sqldb-adventureworks`, **not** `master`—`master` prints `GP_SYSTEM_4`) and open [`sql/02-scale-watch.sql`](../../sql/02-scale-watch.sql). Run it. The script prints the service objective every 5 seconds in the **Messages** tab, for up to 10 minutes. *(Do not use Portal Query Editor for this watch script because it buffers messages until the script finishes.)*

2. In **Cloud Shell**, scale from 2 to 4 vCores:

   ```bash
   az sql db update -g $RG -s $SERVER -n $DB --capacity 4 --no-wait
   ```

3. Track the operation:

   ```bash
   az sql db op list -g $RG -s $SERVER -d $DB \
     --query "[].{op:operation, state:state, pct:percentComplete, started:startTime}" -o table
   ```

4. Watch the SSMS **Messages** tab. While the scale operation runs, the database stays online. When it completes, the connection is dropped briefly and the script fails with a connection error. Reconnect and run the script again. It now reports `GP_Gen5_4`.

   > **Takeaway:** scaling is an online operation, but the final switch-over drops open connections. Applications should use retry logic for transient errors.

5. Scale back to 2 vCores, this time with T-SQL. Open a **new query tab** in SSMS and switch the database dropdown to **`master`** (required for `ALTER DATABASE` and `sys.dm_operation_status`):

   ```sql
   ALTER DATABASE [sqldb-adventureworks] MODIFY (SERVICE_OBJECTIVE = 'GP_Gen5_2');
   ```

   Check progress:

   ```sql
   SELECT operation, state_desc, percent_complete, start_time
   FROM sys.dm_operation_status
   WHERE major_resource_id = 'sqldb-adventureworks'
   ORDER BY start_time DESC;
   ```

## Part B: Move to serverless (10 min)

1. Convert the database to the serverless compute tier. It will scale between 0.5 and 2 vCores and pause after 60 minutes without activity:

   ```bash
   az sql db update -g $RG -s $SERVER -n $DB \
     --compute-model Serverless --family Gen5 \
     --min-capacity 0.5 --capacity 2 --auto-pause-delay 60 -o table
   ```

2. Confirm the new configuration:

   ```bash
   az sql db show -g $RG -s $SERVER -n $DB \
     --query "{sku:currentServiceObjectiveName, min:minCapacity, max:currentSku.capacity, autoPause:autoPauseDelay}" -o table
   ```

   The service objective is now `GP_S_Gen5_2`.

3. In the portal, open the database → **Overview**. Note the **Compute utilization** chart and the **Pause** option.

   > In the serverless tier, compute is billed per second for the vCores actually used. The minimum vCores are always billed while the database is online. Storage is billed even while the database is paused.

## Part C: Create an elastic pool (15 min)

Elastic pools let many databases share one compute budget. This is a common pattern for SaaS applications with one database per customer.

1. Create a General Purpose pool with 2 vCores:

   ```bash
   az sql elastic-pool create -g $RG -s $SERVER -n $POOL \
     --edition GeneralPurpose --family Gen5 --capacity 2 \
     --db-min-capacity 0 --db-max-capacity 1 -o table
   ```

2. Create three small "tenant" databases inside the pool (in Cloud Shell Bash; in PowerShell/CMD run the three `az sql db create` lines individually):

   ```bash
   for t in tenant01 tenant02 tenant03; do
     az sql db create -g $RG -s $SERVER -n sqldb-$t --elastic-pool $POOL --no-wait
   done
   ```

3. List the databases in the pool (repeat until all three appear):

   ```bash
   az sql elastic-pool list-dbs -g $RG -s $SERVER -n $POOL --query "[].name" -o tsv
   ```

4. In the portal, open the elastic pool. Review:
   - **Overview:** pool resource utilization
   - **Settings → Configure:** per-database minimum and maximum vCores, and adding or removing databases

5. Discuss with your table: which of your own workloads would fit an elastic pool, and which would fit serverless?

## Part D: Routine maintenance (5 min)

Index and statistics maintenance works the same way as in SQL Server. Run this against `sqldb-adventureworks`:

```sql
-- Fragmentation of user indexes (change > 0 to > 10 on larger tables)
SELECT OBJECT_NAME(ips.object_id) AS table_name, i.name AS index_name,
       ips.avg_fragmentation_in_percent, ips.page_count
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'LIMITED') AS ips
JOIN sys.indexes AS i ON i.object_id = ips.object_id AND i.index_id = ips.index_id
WHERE ips.page_count > 0
ORDER BY ips.avg_fragmentation_in_percent DESC;

-- Refresh statistics for one table
UPDATE STATISTICS SalesLT.SalesOrderDetail WITH FULLSCAN;
```

> Azure SQL Database has no SQL Server Agent. To schedule jobs, use **elastic jobs**, Azure Automation runbooks, or Azure Functions. Elastic jobs can run T-SQL across many databases and pools on a schedule.

## Checkpoint

- [ ] `sqldb-adventureworks` reports `GP_S_Gen5_2` (serverless)
- [ ] The elastic pool `$POOL` contains three tenant databases
- [ ] You saw the connection drop at the end of a scale operation

Next: [Lab 03: Business continuity](../03-business-continuity/README.md)

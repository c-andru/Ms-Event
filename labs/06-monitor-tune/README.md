# Lab 06: Monitor and tune

**Duration:** 45 minutes
**Deck reference:** slide 10

In this lab you create an alert, run a workload that puts the database under load, find the most expensive queries, and fix them.

> If the database has auto-paused (serverless), the first connection resumes it. This takes about a minute.

## Part A: Create a CPU alert (8 min)

1. Create an action group that sends you an email. Replace the address with your own mailbox:

   ```bash
   ALERT_EMAIL="you@yourcompany.com"
   az monitor action-group create -g $RG -n ag-sqllab --short-name sqllab \
     --action email me $ALERT_EMAIL -o table
   ```

2. Create a metric alert that fires when average CPU goes above 70% over 5 minutes:

   ```bash
   DB_ID=$(az sql db show -g $RG -s $SERVER -n $DB --query id -o tsv)
   az monitor metrics alert create -g $RG -n alert-sql-cpu-high \
     --scopes $DB_ID --condition "avg cpu_percent > 70" \
     --window-size 5m --evaluation-frequency 1m --severity 2 \
     --action ag-sqllab --description "Azure SQL lab: CPU above 70%" -o table
   ```

3. In the portal, open the database → **Monitoring** → **Alerts** → **Alert rules** to confirm the rule. You may receive the alert email while the workload runs in Part B.

## Part B: Generate a workload (10 min)

1. In SSMS (Microsoft Entra MFA), connect to `sqldb-adventureworks` and run [`sql/06-workload-setup.sql`](../../sql/06-workload-setup.sql). It creates `dbo.Orders` with about one million rows and no supporting indexes. This takes 1–2 minutes.

2. Open [`sql/06-workload-run.sql`](../../sql/06-workload-run.sql) in **three separate query windows**. In each window, select **Query** → **Query Options** → **Results** → **Discard results after execution**, so that SSMS doesn't collect thousands of result sets. Then run all three at the same time. The script sends ad hoc queries with literal values for about 10 minutes. Applications often do this, and it is hard on the plan cache.

3. While the workload runs, open the database → **Overview** in the portal and watch **Compute utilization**. Then open **Monitoring** → **Metrics**, add **CPU percentage** and **Data IO percentage**, and set the time range to the last 30 minutes.

## Part C: Find the expensive queries (12 min)

1. In the portal, open the database → **Intelligent Performance** → **Query Performance Insight**.
   - On the **Resource Consuming Queries** tab, find the query with the highest CPU and select it to see its text and history.
   - On the **Long Running Queries** tab, switch the metric between **duration** and **execution count**.

2. Run the Query Store section of [`sql/06-diagnose.sql`](../../sql/06-diagnose.sql) in a new SSMS window. It returns the top queries by total CPU from Query Store, which is the same data that Query Performance Insight shows.

3. Run the missing-index section of the same script. It suggests an index on `dbo.Orders (CustomerID)`.

## Part D: Fix and verify (10 min)

1. Stop the three workload windows (**Cancel Executing Query**).

2. Turn on forced parameterization for the database. Every literal-value query then shares one plan:

   ```sql
   ALTER DATABASE CURRENT SET PARAMETERIZATION FORCED;
   ```

3. Create the suggested index:

   ```sql
   CREATE INDEX IX_Orders_CustomerID ON dbo.Orders (CustomerID) INCLUDE (Amount, OrderDate);
   ```

4. Restart the workload in **one** window for 2–3 minutes, then refresh **Query Performance Insight** and the **CPU percentage** metric. CPU usage and query duration drop sharply.

## Part E: Turn on automatic tuning (5 min)

1. Enable automatic plan correction and automatic index management:

   ```sql
   ALTER DATABASE CURRENT SET AUTOMATIC_TUNING (FORCE_LAST_GOOD_PLAN = ON, CREATE_INDEX = ON, DROP_INDEX = OFF);

   SELECT name, desired_state_desc, actual_state_desc, reason_desc
   FROM sys.database_automatic_tuning_options;
   ```

2. In the portal, open **Intelligent Performance** → **Automatic tuning** and confirm the settings. Open **Performance recommendations** to see where the service lists recommendations.

   > Automatic tuning learns from the workload over time. Index recommendations usually appear after a day or more of representative activity, so you won't see new ones during the lab. Plan corrections are verified automatically and rolled back if performance gets worse.

### (Optional) Database watcher

If time allows, open **Database watchers** in the portal search bar and select **+ Create** to review the options. Database watcher collects detailed monitoring data from many databases into Azure Data Explorer or Microsoft Fabric dashboards. Don't create one in this lab, because it provisions extra billable resources.

## Checkpoint

- [ ] The CPU alert rule exists
- [ ] You found the top query in Query Performance Insight and in Query Store
- [ ] CPU dropped after forced parameterization and the new index
- [ ] Automatic tuning shows `FORCE_LAST_GOOD_PLAN` and `CREATE_INDEX` as `ON`

Next: [Lab 07: Cost optimisation](../07-cost-optimisation/README.md)

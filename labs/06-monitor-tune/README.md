# Lab 06: Monitor and tune

**Duration:** 30 minutes
**Deck reference:** slide 10

In this lab you create an alert, run a workload that puts the database under load, and find the most expensive queries and missing indexes.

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

1. In **SSMS**, connect to `sqldb-adventureworks` and run [`sql/06-workload-setup.sql`](../../sql/06-workload-setup.sql) once. Wait until it finishes (`rows_loaded: 1000000`, takes 1–2 minutes).

2. Open [`sql/06-workload-run.sql`](../../sql/06-workload-run.sql), copy its contents, and paste it into **three separate New Query (`Ctrl+N`) windows** connected to `sqldb-adventureworks`. In each of those three workload windows, select **Query** → **Query Options** → **Results** → **Grid** → check **Discard results after execution** → **OK**, then click **Execute** on all three at the same time. The script sends ad hoc queries with literal values for about 10 minutes.

3. While the workload runs, open the database → **Overview** in the portal and watch **Compute utilization**. Then open **Monitoring** → **Metrics**, add **CPU percentage** and **Data IO percentage**, and set the time range to the last 30 minutes.

## Part C: Find the expensive queries (12 min)

1. In the portal, open the database → **Intelligent Performance** → **Query Performance Insight**.
   - On the **Resource Consuming Queries** tab, find the query with the highest CPU and select it to see its text and history.
   - On the **Long Running Queries** tab, switch the metric between **duration** and **execution count**.

2. Run the Query Store section of [`sql/06-diagnose.sql`](../../sql/06-diagnose.sql) in a **fourth** SSMS window against `sqldb-adventureworks` *(make sure **Discard results after execution** is **unchecked** on this window so you see the result tables)*. It returns the top queries by total CPU from Query Store, which is the same data that Query Performance Insight shows.

3. Run the missing-index section of the same script. It suggests an index on `dbo.Orders (CustomerID)`.

4. Stop the three workload windows (**Cancel Executing Query**) once you have reviewed the diagnostics.

## Checkpoint

- [ ] The CPU alert rule exists
- [ ] You found the top query in Query Performance Insight and in Query Store
- [ ] You stopped the three workload windows

Next: [Lab 07: Cost optimisation](../07-cost-optimisation/README.md)

# Lab 03: Business continuity

**Duration:** 50 minutes
**Deck reference:** slide 7

In this lab you configure backup retention, recover from an accidental data deletion with a point-in-time restore, and protect the database with a failover group in a second region.

> **Plan your time:** the restore in Part B runs in the background for about 10–15 minutes. Start it, then move on to Part C and come back to verify it.

## Part A: Review and configure backups (10 min)

Azure SQL Database takes full, differential and transaction log backups automatically. You set how long they are kept.

1. Check the earliest point you can restore to:

   ```bash
   az sql db show -g $RG -s $SERVER -n $DB --query "{earliestRestore:earliestRestoreDate, backupRedundancy:requestedBackupStorageRedundancy}" -o table
   ```

2. Set short-term retention (point-in-time restore) to 14 days, with differential backups every 12 hours:

   ```bash
   az sql db str-policy set -g $RG -s $SERVER -n $DB --retention-days 14 --diffbackup-hours 12 -o table
   ```

3. Add a long-term retention (LTR) policy: keep weekly backups for 4 weeks, monthly backups for 12 months and the first weekly backup of each year for 5 years.

   > **Important:** Azure SQL does not allow LTR on a Serverless database while auto-pause is enabled (`LtrConfigPolicyUnsupportedIfAutoPauseEnabled`). Disable auto-pause (`--auto-pause-delay -1`) first, then set LTR:

   ```bash
   az sql db update -g $RG -s $SERVER -n $DB --auto-pause-delay -1 -o table

   az sql db ltr-policy set -g $RG -s $SERVER -n $DB \
     --weekly-retention P4W --monthly-retention P12M \
     --yearly-retention P5Y --week-of-year 1 -o table
   ```

4. In the portal, open the **server** → **Data management** → **Backups**. Review the **Retention policies** and **Available backups** tabs.

> Short-term retention can be set from 1 to 35 days. LTR can keep backups for up to 10 years and is stored separately from the database.

## Part B: Recover from a mistake with point-in-time restore (15 min)

1. In SSMS, connected to `sqldb-adventureworks`, record the current UTC time (in ISO-8601 format) and row count:

   ```sql
   SELECT CONVERT(varchar(19), SYSUTCDATETIME(), 126) + 'Z' AS now_utc,
          COUNT(*) AS order_lines
   FROM SalesLT.SalesOrderDetail;
   ```

   Copy the `now_utc` value (for example, `2026-12-16T12:10:53Z`). You will restore to this exact point.

2. Wait at least **one minute**, then simulate the mistake:

   ```sql
   DELETE FROM SalesLT.SalesOrderDetail;   -- forgot the WHERE clause
   SELECT COUNT(*) AS order_lines FROM SalesLT.SalesOrderDetail;
   ```

3. In Cloud Shell, restore the database to the time you recorded, as a new database (use exact `YYYY-MM-DDTHH:MM:SSZ` format with `T` and `Z`, no spaces or fractional seconds):

   ```bash
   RESTORE_POINT="2026-12-16T12:10:53Z"   # replace with your now_utc value
   az sql db restore -g $RG -s $SERVER -n $DB \
     --dest-name ${DB}-restored --time "$RESTORE_POINT" --no-wait
   ```

4. Move on to Part C while the restore runs in the background. *(Note: right after `--no-wait`, `az sql db show` may return `ResourceNotFound` for the first 1–2 minutes while Azure provisions the copy.)* Come back later and check whether the restore has finished:

   ```bash
   az sql db show -g $RG -s $SERVER -n ${DB}-restored --query status -o tsv
   ```

5. When the status is `Online`, verify the recovery in SSMS. Connect to `sqldb-adventureworks-restored`:

   ```sql
   SELECT COUNT(*) AS order_lines FROM SalesLT.SalesOrderDetail;   -- original row count is back
   ```

   > In a real incident you would either copy the missing rows back into the original database, or rename the databases and point the application at the restored copy.

6. Delete the restored copy to save cost:

   ```bash
   az sql db delete -g $RG -s $SERVER -n ${DB}-restored --yes
   ```

## Part C: Protect against a regional outage with a failover group (25 min)

A failover group replicates one or more databases to a server in another region. It also gives you listener endpoints that don't change after failover, so the connection string stays the same.

1. Create the secondary server in the DR region, with the same admin login:

   ```bash
   az sql server create --name $SERVER_DR --resource-group $RG --location $LOCATION_DR \
     --admin-user $SQL_ADMIN --admin-password "$SQL_PASSWORD" --minimal-tls-version 1.2 -o table

   az sql server firewall-rule create -g $RG --server $SERVER_DR --name AllowLaptop \
     --start-ip-address $CLIENT_IP --end-ip-address $CLIENT_IP -o table
   ```

   > Server-level firewall rules are **not** replicated. Each server in a failover group needs its own rules.
   >
   > The DR server lives in your same resource group, even though it is in another region. A resource group only stores metadata; its resources can be in any region.

2. Create the failover group and add the database to it. This creates the geo-secondary database and starts seeding:

   ```bash
   az sql failover-group create --name $FOG -g $RG --server $SERVER \
     --partner-server $SERVER_DR --add-db $DB \
     --failover-policy Automatic --grace-period 1 -o table
   ```

3. Check the replication state. Repeat until `state` shows `CATCH_UP`, which means seeding is complete (usually 2–5 minutes for this database):

   ```bash
   az sql db replica list-links -g $RG -s $SERVER -n $DB \
     --query "[].{partner:partnerServer, role:partnerRole, state:replicationState}" -o table
   ```

4. In SSMS, connect using the **read-write listener**, `<fog-name>.database.windows.net`. Print the name with `echo $FOG`. Use SQL authentication and run:

   ```sql
   SELECT @@SERVERNAME AS connected_server, DATABASEPROPERTYEX(DB_NAME(), 'Updateability') AS updateability;
   ```

5. Open a second connection to the **read-only listener**, `<fog-name>.secondary.database.windows.net`. In the SSMS connection dialog, click **Advanced...** and set **Application Intent** to **`ReadOnly`** (or under **Options** → **Additional Connection Parameters**, add `ApplicationIntent=ReadOnly`). Run the same query against `sqldb-adventureworks`. `updateability` returns `READ_ONLY`.

6. Perform a planned failover to the DR region. Run the command against the **secondary** server:

   ```bash
   az sql failover-group set-primary -g $RG --server $SERVER_DR --name $FOG
   az sql failover-group show -g $RG --server $SERVER_DR --name $FOG --query "{role:replicationRole, partner:partnerServers[0].replicationRole}" -o table
   ```

7. Reconnect to the read-write listener in SSMS and run the query again. `@@SERVERNAME` now shows the DR server, and your connection string did not change.

8. Fail back to the primary region and wait for this command to finish **before** running Step 9:

   ```bash
   az sql failover-group set-primary -g $RG --server $SERVER --name $FOG
   ```

9. **Clean up the DR resources** (only after Step 8 completes, otherwise `failover-group delete` on `$SERVER` fails because `$SERVER` is still secondary). Delete the failover group, then the secondary server, which also deletes its database:

   ```bash
   az sql failover-group delete -g $RG --server $SERVER --name $FOG
   az sql server delete -g $RG --name $SERVER_DR --yes
   ```

   Confirm only your primary server remains:

   ```bash
   az sql server list -g $RG -o table
   ```

   > In production you keep the failover group in place. If you use customer-managed TDE keys (Lab 05), both servers must have access to the key.

## Checkpoint

- [ ] PITR retention is 14 days and an LTR policy is in place
- [ ] The restored database had the original row count
- [ ] You failed over to the DR region and back without changing the connection string
- [ ] The restored copy, the failover group and the DR server have been deleted

Next: [Lab 04: Secure access](../04-secure-access/README.md)

# Lab 05: Data protection

**Duration:** 55 minutes
**Deck reference:** slide 9

In this lab you protect data in transit, at rest and in use. You then limit what each user can see with row-level security and dynamic data masking.

> Connect to `sqldb-adventureworks` in SSMS with **Microsoft Entra MFA** for every step in this lab.

## Part A: Encryption in transit (5 min)

1. Confirm the minimum TLS version enforced by the server:

   ```bash
   az sql server show -g $RG -n $SERVER --query minimalTlsVersion -o tsv
   ```

2. In SSMS, confirm that your own session is encrypted:

   ```sql
   SELECT session_id, encrypt_option, protocol_type, auth_scheme
   FROM sys.dm_exec_connections
   WHERE session_id = @@SPID;
   ```

   `encrypt_option` returns `TRUE`. Azure SQL Database always encrypts connections.

## Part B: Transparent Data Encryption with a customer-managed key (15 min)

TDE encrypts data files, log files and backups at rest. It is on by default with a service-managed key. Here you switch to a key that you control in Azure Key Vault.

1. Check the current TDE state:

   ```sql
   SELECT DB_NAME(database_id) AS database_name, encryption_state_desc, encryptor_type
   FROM sys.dm_database_encryption_keys;
   ```

   `encryption_state_desc` is `ENCRYPTED`.

2. Create a Key Vault with purge protection, which TDE requires. It uses the **access policy** permission model, because your lab account can manage access policies on your own vault but can't create Azure role assignments:

   ```bash
   az keyvault create -g $RG -n $KV -l $LOCATION \
     --enable-rbac-authorization false --enable-purge-protection true \
     --retention-days 7 -o table

   az keyvault set-policy -n $KV --object-id $MY_OID \
     --key-permissions create get list update delete -o none
   ```

3. Create an RSA key:

   ```bash
   az keyvault key create --vault-name $KV -n sql-tde-key --kty RSA --size 3072 -o table
   KID=$(az keyvault key show --vault-name $KV -n sql-tde-key --query key.kid -o tsv)
   ```

4. Give the SQL server a managed identity and allow it to use the key:

   ```bash
   az sql server update -g $RG -n $SERVER -i -o none
   SQL_MI=$(az sql server show -g $RG -n $SERVER --query identity.principalId -o tsv)

   az keyvault set-policy -n $KV --object-id $SQL_MI \
     --key-permissions get wrapKey unwrapKey -o none
   ```

   > In production, Microsoft recommends Azure RBAC for Key Vault, with the **Key Vault Crypto Service Encryption User** role for the server identity. The lab uses access policies only because participant accounts can't assign roles.

5. Add the key to the server and make it the TDE protector:

   ```bash
   az sql server key create -g $RG --server $SERVER --kid $KID -o table
   az sql server tde-key set -g $RG --server $SERVER --server-key-type AzureKeyVault --kid $KID -o table
   az sql server tde-key show -g $RG --server $SERVER --query "{type:serverKeyType, uri:uri}" -o table
   ```

6. In the portal, open the server → **Security** → **Transparent data encryption**. It now shows **Customer-managed key**.

   > With a customer-managed key you control rotation and can revoke access. If the key is deleted or access is removed, the database becomes inaccessible. Always back up keys and keep purge protection on.

## Part C: Always Encrypted (15 min)

Always Encrypted encrypts selected columns inside the client driver. The database engine only ever sees ciphertext.

1. Run the **Part C setup** section of [`sql/05-data-protection.sql`](../../sql/05-data-protection.sql). It creates `dbo.CustomerPII` with sample national ID and card numbers.

2. In SSMS **Object Explorer**, right-click `dbo.CustomerPII` → **Encrypt Columns...** and step through the wizard:
   - **Column selection:** `NationalID` → **Deterministic** (this still allows equality lookups); `CardNumber` → **Randomized** (stronger, but no lookups)
   - **Master key configuration:** **Auto generate column master key**, stored in the **Windows certificate store – Current User**
   - **Run settings:** **Proceed to finish now**

3. Query the table on your current connection:

   ```sql
   SELECT * FROM dbo.CustomerPII;
   ```

   `NationalID` and `CardNumber` show as binary ciphertext.

4. Open a **new connection** with the client driver allowed to decrypt. In the SSMS connect dialog, select **Options** → **Always Encrypted** → **Enable Always Encrypted**. Connect, open a new query window on that connection and run the same `SELECT`. The values now appear in plaintext, because this client holds the master key.

5. Run a parameterized lookup on the deterministic column. In the query window, select **Query** → **Query Options** → **Advanced** → **Enable Parameterization for Always Encrypted**, then run:

   ```sql
   DECLARE @id char(11) = '123-45-6789';
   SELECT CustomerID, NationalID FROM dbo.CustomerPII WHERE NationalID = @id;
   ```

> The column master key exists only in your laptop's certificate store. A database administrator without that key can never read these columns. In production, store the master key in Azure Key Vault.

## Part D: Row-level security (10 min)

Each customer in `SalesLT.Customer` has a `SalesPerson` value such as `adventure-works\pamela0`. You restrict each sales rep to their own customers.

1. Run the **Part D** section of [`sql/05-data-protection.sql`](../../sql/05-data-protection.sql). It:
   - creates test users `pamela0`, `jillian0` and `salesmanager` (without logins)
   - creates a predicate function and a security policy on `SalesLT.Customer`
   - runs `SELECT COUNT(*)` as each user

2. Compare the results: each sales rep sees only their own customers, and `salesmanager` sees all of them.

3. As `pamela0`, try to insert a customer assigned to another rep. The block predicate rejects it.

## Part E: Dynamic data masking (10 min)

1. Run the **Part E** section of [`sql/05-data-protection.sql`](../../sql/05-data-protection.sql). It masks `EmailAddress` and `Phone`, creates a `support_agent` user, and queries the data as that user.

2. Compare the output: `support_agent` sees `aXXX@XXXX.com` and `XXX-XXX-0173`, while `salesmanager` (granted `UNMASK`) sees the real values.

3. In the portal, open the database → **Security** → **Dynamic Data Masking** and review the masking rules you created. The portal can also recommend columns to mask.

> Masking limits exposure in query results only. It doesn't encrypt the data. Combine it with RLS and least-privilege permissions.

## Checkpoint

- [ ] TDE shows a customer-managed key from your Key Vault
- [ ] `dbo.CustomerPII` columns are unreadable without the Always Encrypted setting
- [ ] Sales reps see only their own customers
- [ ] `support_agent` sees masked email addresses and phone numbers

Next: [Lab 06: Monitor and tune](../06-monitor-tune/README.md)

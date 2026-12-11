-- Lab 04: Secure access
-- Run against sqldb-adventureworks, connected with Microsoft Entra MFA.

------------------------------------------------------------------------
-- Part B: Microsoft Entra identity for an application
------------------------------------------------------------------------
-- Replace the placeholder with: az identity show -g $RG -n id-sqllab-app --query principalId -o tsv
CREATE USER [id-sqllab-app] FROM EXTERNAL PROVIDER
    WITH OBJECT_ID = '00000000-0000-0000-0000-000000000000';
ALTER ROLE db_datareader ADD MEMBER [id-sqllab-app];

SELECT name, type_desc, authentication_type_desc
FROM sys.database_principals
WHERE type IN ('E', 'X', 'S') AND principal_id > 4;
GO

------------------------------------------------------------------------
-- Part E: Data discovery and classification
------------------------------------------------------------------------
-- Labels applied in the portal
SELECT SCHEMA_NAME(o.schema_id) AS schema_name, o.name AS table_name,
       c.name AS column_name, sc.label, sc.information_type, sc.rank_desc
FROM sys.sensitivity_classifications AS sc
JOIN sys.objects AS o ON o.object_id = sc.major_id
JOIN sys.columns AS c ON c.object_id = sc.major_id AND c.column_id = sc.minor_id;

-- Add a classification manually
ADD SENSITIVITY CLASSIFICATION TO SalesLT.Customer.LastName
WITH (LABEL = 'Confidential', INFORMATION_TYPE = 'Name', RANK = MEDIUM);
GO

------------------------------------------------------------------------
-- (Optional) Ledger: tamper-evident history
------------------------------------------------------------------------
CREATE TABLE dbo.AccountBalance
(
    AccountId   int           NOT NULL PRIMARY KEY,
    Holder      nvarchar(50)  NOT NULL,
    Balance     decimal(10,2) NOT NULL
)
WITH (SYSTEM_VERSIONING = ON, LEDGER = ON);
GO

INSERT INTO dbo.AccountBalance VALUES (1, N'Asha', 50), (2, N'Rahul', 500);
UPDATE dbo.AccountBalance SET Balance = 100 WHERE AccountId = 1;
GO

-- Full history, including who changed what and in which transaction
SELECT * FROM dbo.AccountBalance_Ledger ORDER BY ledger_transaction_id, ledger_sequence_number;

-- Generate a database digest. Stored digests are what you verify the ledger against later.
EXECUTE sys.sp_generate_database_ledger_digest;
GO

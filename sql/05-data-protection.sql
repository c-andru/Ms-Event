-- Lab 05: Data protection
-- Run against sqldb-adventureworks, connected with Microsoft Entra MFA.
-- Run one section at a time.

------------------------------------------------------------------------
-- Part C setup: table for Always Encrypted
------------------------------------------------------------------------
CREATE TABLE dbo.CustomerPII
(
    CustomerID  int          NOT NULL PRIMARY KEY,
    FullName    nvarchar(60) NOT NULL,
    NationalID  char(11)     COLLATE Latin1_General_BIN2 NOT NULL,
    CardNumber  varchar(19)  NOT NULL
);

INSERT INTO dbo.CustomerPII (CustomerID, FullName, NationalID, CardNumber) VALUES
 (1, N'Asha Menon',   '123-45-6789', '4111-1111-1111-1111'),
 (2, N'Rahul Verma',  '987-65-4321', '5500-0000-0000-0004'),
 (3, N'Priya Nair',   '555-12-3456', '3400-000000-00009'),
 (4, N'Vikram Singh', '222-33-4444', '6011-0000-0000-0004');

SELECT * FROM dbo.CustomerPII;
GO

------------------------------------------------------------------------
-- Part D: Row-level security
------------------------------------------------------------------------
CREATE USER pamela0      WITHOUT LOGIN;
CREATE USER jillian0     WITHOUT LOGIN;
CREATE USER salesmanager WITHOUT LOGIN;
CREATE USER support_agent WITHOUT LOGIN;   -- used in Part E
GRANT SELECT, INSERT ON SalesLT.Customer TO pamela0, jillian0, salesmanager;
GRANT SELECT ON SalesLT.Customer TO support_agent;
GO

CREATE SCHEMA Security;
GO

CREATE FUNCTION Security.fn_CustomerPredicate (@SalesPerson nvarchar(256))
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS allowed
    WHERE @SalesPerson = N'adventure-works\' + USER_NAME()        -- reps see their own customers
       OR USER_NAME() IN (N'salesmanager', N'support_agent')      -- these roles see all customers
       OR IS_MEMBER('db_owner') = 1;                              -- administrators
GO

CREATE SECURITY POLICY Security.CustomerPolicy
    ADD FILTER PREDICATE Security.fn_CustomerPredicate(SalesPerson) ON SalesLT.Customer,
    ADD BLOCK  PREDICATE Security.fn_CustomerPredicate(SalesPerson) ON SalesLT.Customer AFTER INSERT
WITH (STATE = ON);
GO

-- Test: row counts per user
EXECUTE AS USER = 'pamela0';
SELECT USER_NAME() AS as_user, COUNT(*) AS visible_customers FROM SalesLT.Customer;
REVERT;

EXECUTE AS USER = 'jillian0';
SELECT USER_NAME() AS as_user, COUNT(*) AS visible_customers FROM SalesLT.Customer;
REVERT;

EXECUTE AS USER = 'salesmanager';
SELECT USER_NAME() AS as_user, COUNT(*) AS visible_customers FROM SalesLT.Customer;
REVERT;
GO

-- Test: block predicate. pamela0 cannot insert a customer for another rep (expect error 33504).
EXECUTE AS USER = 'pamela0';
INSERT INTO SalesLT.Customer (NameStyle, FirstName, LastName, SalesPerson, PasswordHash, PasswordSalt)
VALUES (0, N'Test', N'Customer', N'adventure-works\jillian0', 'x', 'x');
REVERT;
GO

------------------------------------------------------------------------
-- Part E: Dynamic data masking
------------------------------------------------------------------------
ALTER TABLE SalesLT.Customer ALTER COLUMN EmailAddress ADD MASKED WITH (FUNCTION = 'email()');
ALTER TABLE SalesLT.Customer ALTER COLUMN Phone        ADD MASKED WITH (FUNCTION = 'partial(0,"XXX-XXX-",4)');
GRANT UNMASK TO salesmanager;
GO

EXECUTE AS USER = 'support_agent';
SELECT TOP (5) USER_NAME() AS as_user, FirstName, LastName, EmailAddress, Phone FROM SalesLT.Customer;
REVERT;

EXECUTE AS USER = 'salesmanager';
SELECT TOP (5) USER_NAME() AS as_user, FirstName, LastName, EmailAddress, Phone FROM SalesLT.Customer;
REVERT;
GO

-- Masking rules defined in the database
SELECT OBJECT_NAME(object_id) AS table_name, name AS column_name, masking_function
FROM sys.masked_columns;
GO

-- Lab 05: Data protection
-- Run against sqldb-adventureworks (connected with sqladmin or Microsoft Entra).
-- Run one section at a time (or omit GO lines if using Portal Query Editor).

------------------------------------------------------------------------
-- Part C: Row-level security
------------------------------------------------------------------------
CREATE USER pamela0       WITHOUT LOGIN;
CREATE USER jillian0      WITHOUT LOGIN;
CREATE USER salesmanager  WITHOUT LOGIN;
CREATE USER support_agent WITHOUT LOGIN;   -- used in Part D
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
BEGIN TRY
    INSERT INTO SalesLT.Customer (NameStyle, FirstName, LastName, SalesPerson, PasswordHash, PasswordSalt)
    VALUES (0, N'Test', N'Customer', N'adventure-works\jillian0', 'x', 'x');
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS blocked_err, ERROR_MESSAGE() AS blocked_msg;
END CATCH;
REVERT;
GO

------------------------------------------------------------------------
-- Part D: Dynamic data masking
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

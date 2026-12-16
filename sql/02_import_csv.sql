USE RetailInventoryDW;
GO
-- Load the chosen CSV as the complete snapshot for this project.
-- Change the file path to the path visible to the SQL Server service.
SET XACT_ABORT ON;
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM stg.Inventory;
    BULK INSERT stg.Inventory
    FROM 'C:\Users\Public\Documents\RetailDW\retail_store_inventory.csv'
    WITH (FORMAT = 'CSV', FIRSTROW = 2, CODEPAGE = '65001',
          ROWTERMINATOR = '0x0a', TABLOCK, MAXERRORS = 0);
    IF NOT EXISTS (SELECT 1 FROM stg.Inventory)
        THROW 50001, 'The CSV contains no data rows.', 1;
    COMMIT;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    THROW;
END CATCH;
SELECT COUNT(*) AS StagedRows FROM stg.Inventory;

USE RetailInventoryDW;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
DROP TABLE IF EXISTS #Clean;
DROP TABLE IF EXISTS #Mapped;

BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @LockResult int;
    EXEC @LockResult = sys.sp_getapplock
        @Resource = N'RetailInventoryDW_ETL', @LockMode = N'Exclusive', @LockTimeout = 10000;
    IF @LockResult < 0 THROW 50005, 'Could not acquire the ETL lock.', 1;

    SELECT TRY_CONVERT(date, NULLIF(TRIM([Date]), N''), 23) AS SaleDate,
           NULLIF(TRIM([Store ID]), N'') AS StoreId,
           NULLIF(TRIM([Product ID]), N'') AS ProductId,
           NULLIF(TRIM([Category]), N'') AS Category,
           NULLIF(TRIM([Region]), N'') AS Region,
           TRY_CONVERT(int, NULLIF(TRIM([Units Sold]), N'')) AS UnitsSold,
           TRY_CONVERT(decimal(12,2), NULLIF(TRIM([Price]), N'')) AS UnitPrice,
           TRY_CONVERT(decimal(5,2), NULLIF(TRIM([Discount]), N'')) AS DiscountPct,
           TRY_CONVERT(int, NULLIF(TRIM([Inventory Level]), N'')) AS InventoryLevel,
           TRY_CONVERT(int, NULLIF(TRIM([Units Ordered]), N'')) AS UnitsOrdered
    INTO #Clean
    FROM stg.Inventory WITH (TABLOCK, HOLDLOCK);

    IF NOT EXISTS (SELECT 1 FROM #Clean)
        THROW 50002, 'Import source rows before running ETL.', 1;

    IF EXISTS (
        SELECT 1 FROM #Clean
        WHERE SaleDate IS NULL OR StoreId IS NULL OR ProductId IS NULL
           OR Category IS NULL OR Region IS NULL
           OR UnitsSold IS NULL OR UnitsSold < 0 OR UnitPrice IS NULL OR UnitPrice < 0
           OR DiscountPct IS NULL OR DiscountPct NOT BETWEEN 0 AND 100
           OR InventoryLevel IS NULL OR InventoryLevel < 0
           OR UnitsOrdered IS NULL OR UnitsOrdered < 0
    )
    BEGIN
        SELECT * FROM #Clean
        WHERE SaleDate IS NULL OR StoreId IS NULL OR ProductId IS NULL
           OR Category IS NULL OR Region IS NULL
           OR UnitsSold IS NULL OR UnitsSold < 0 OR UnitPrice IS NULL OR UnitPrice < 0
           OR DiscountPct IS NULL OR DiscountPct NOT BETWEEN 0 AND 100
           OR InventoryLevel IS NULL OR InventoryLevel < 0
           OR UnitsOrdered IS NULL OR UnitsOrdered < 0;
        THROW 50003, 'Invalid source values. See the preceding result set.', 1;
    END;

    IF EXISTS (
        SELECT 1 FROM #Clean
        GROUP BY SaleDate, StoreId, ProductId HAVING COUNT(*) > 1
    )
    BEGIN
        SELECT SaleDate, StoreId, ProductId, COUNT(*) AS SourceRows
        FROM #Clean GROUP BY SaleDate, StoreId, ProductId HAVING COUNT(*) > 1;
        THROW 50004, 'Duplicate date/store/product keys.', 1;
    END;

    DELETE FROM dw.FactInventory;
    DELETE FROM dw.FactSales;
    DELETE FROM dw.DimDate;
    DELETE FROM dw.DimProduct;
    DELETE FROM dw.DimStore;

    INSERT dw.DimDate (SaleDate) SELECT DISTINCT SaleDate FROM #Clean;
    INSERT dw.DimProduct (ProductId, Category)
        SELECT DISTINCT ProductId, Category FROM #Clean;
    INSERT dw.DimStore (StoreId, Region)
        SELECT DISTINCT StoreId, Region FROM #Clean;

    SELECT c.SaleDate, s.StoreKey, p.ProductKey, c.UnitsSold, c.UnitPrice,
           c.DiscountPct, c.InventoryLevel, c.UnitsOrdered
    INTO #Mapped
    FROM #Clean AS c
    JOIN dw.DimProduct AS p ON p.ProductId = c.ProductId AND p.Category = c.Category
    JOIN dw.DimStore AS s ON s.StoreId = c.StoreId AND s.Region = c.Region;

    INSERT dw.FactSales (SaleDate, StoreKey, ProductKey, UnitsSold, UnitPrice, DiscountPct)
        SELECT SaleDate, StoreKey, ProductKey, UnitsSold, UnitPrice, DiscountPct FROM #Mapped;
    INSERT dw.FactInventory (SaleDate, StoreKey, ProductKey, InventoryLevel, UnitsOrdered)
        SELECT SaleDate, StoreKey, ProductKey, InventoryLevel, UnitsOrdered FROM #Mapped;
    COMMIT;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    THROW;
END CATCH;
SELECT (SELECT COUNT(*) FROM #Clean) AS SourceRows,
       (SELECT COUNT(*) FROM dw.FactSales) AS SalesRows,
       (SELECT COUNT(*) FROM dw.FactInventory) AS InventoryRows;


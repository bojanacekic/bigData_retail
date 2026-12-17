USE RetailInventoryDW;
GO
CREATE OR ALTER VIEW dw.vDailyRetail AS
SELECT fs.SaleDate, d.[Year], d.[Quarter], d.[Month],
       s.StoreId, s.Region, p.ProductId, p.Category,
       fs.UnitsSold, fs.UnitPrice, fs.DiscountPct, fs.GrossSales,
       fi.InventoryLevel, fi.UnitsOrdered
FROM dw.FactSales AS fs
JOIN dw.DimDate AS d ON d.SaleDate = fs.SaleDate
JOIN dw.DimStore AS s ON s.StoreKey = fs.StoreKey
JOIN dw.DimProduct AS p ON p.ProductKey = fs.ProductKey
JOIN dw.FactInventory AS fi ON fi.SaleDate = fs.SaleDate
    AND fi.StoreKey = fs.StoreKey AND fi.ProductKey = fs.ProductKey;
GO

-- Roll-up: same rows aggregated by year, quarter and month.
SELECT [Year], [Quarter], [Month], SUM(CONVERT(bigint, UnitsSold)) AS UnitsSold,
       SUM(GrossSales) AS GrossSales
FROM dw.vDailyRetail
GROUP BY ROLLUP ([Year], [Quarter], [Month])
ORDER BY [Year], [Quarter], [Month];

-- Slice and drill-down: from a product category to daily store results.
SELECT SaleDate, StoreId, SUM(CONVERT(bigint, UnitsSold)) AS UnitsSold
FROM dw.vDailyRetail
WHERE Category = N'Groceries'
GROUP BY SaleDate, StoreId
ORDER BY SaleDate, StoreId;

-- Dice: stock levels and demand for the first quarter, selected stores and categories.
SELECT StoreId, Category, COUNT_BIG(*) AS ProductDayRecords,
       AVG(CONVERT(decimal(18,2), InventoryLevel)) AS AvgRecordedStock,
       SUM(CONVERT(bigint, CASE WHEN InventoryLevel <= 75 THEN 1 ELSE 0 END)) AS LowStockProductDays,
       SUM(CONVERT(bigint, UnitsOrdered)) AS UnitsOrdered
FROM dw.vDailyRetail
WHERE SaleDate >= '20220101' AND SaleDate < '20220401'
  AND StoreId IN (N'S001', N'S002') AND Category IN (N'Groceries', N'Toys')
GROUP BY StoreId, Category
ORDER BY LowStockProductDays DESC, StoreId, Category;

-- Pivot: store rows and category columns.
SELECT StoreId, Electronics, Clothing, Groceries, Toys, Furniture
FROM (
    SELECT StoreId, Category, CONVERT(bigint, UnitsSold) AS UnitsSold FROM dw.vDailyRetail
) AS source
PIVOT (
    SUM(UnitsSold) FOR Category IN ([Electronics], [Clothing], [Groceries], [Toys], [Furniture])
) AS result
ORDER BY StoreId;

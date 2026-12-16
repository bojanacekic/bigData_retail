IF DB_ID(N'RetailInventoryDW') IS NULL
    CREATE DATABASE RetailInventoryDW;
GO
USE RetailInventoryDW;
GO
IF SCHEMA_ID(N'stg') IS NULL EXEC(N'CREATE SCHEMA stg');
IF SCHEMA_ID(N'dw') IS NULL EXEC(N'CREATE SCHEMA dw');
GO
IF OBJECT_ID(N'stg.Inventory', N'U') IS NULL
CREATE TABLE stg.Inventory (
    [Date] nvarchar(100), [Store ID] nvarchar(100), [Product ID] nvarchar(100),
    [Category] nvarchar(100), [Region] nvarchar(100), [Inventory Level] nvarchar(100),
    [Units Sold] nvarchar(100), [Units Ordered] nvarchar(100),
    [Demand Forecast] nvarchar(100), [Price] nvarchar(100), [Discount] nvarchar(100),
    [Weather Condition] nvarchar(100), [Holiday/Promotion] nvarchar(100),
    [Competitor Pricing] nvarchar(100), [Seasonality] nvarchar(100)
);
IF OBJECT_ID(N'dw.DimDate', N'U') IS NULL
CREATE TABLE dw.DimDate (
    SaleDate date PRIMARY KEY,
    [Year] AS DATEPART(year, SaleDate),
    [Quarter] AS DATEPART(quarter, SaleDate),
    [Month] AS DATEPART(month, SaleDate)
);
IF OBJECT_ID(N'dw.DimProduct', N'U') IS NULL
CREATE TABLE dw.DimProduct (
    ProductKey int IDENTITY PRIMARY KEY,
    ProductId nvarchar(100) NOT NULL,
    Category nvarchar(100) NOT NULL,
    UNIQUE (ProductId, Category)
);
IF OBJECT_ID(N'dw.DimStore', N'U') IS NULL
CREATE TABLE dw.DimStore (
    StoreKey int IDENTITY PRIMARY KEY,
    StoreId nvarchar(100) NOT NULL,
    Region nvarchar(100) NOT NULL,
    UNIQUE (StoreId, Region)
);
IF OBJECT_ID(N'dw.FactSales', N'U') IS NULL
CREATE TABLE dw.FactSales (
    SaleDate date NOT NULL REFERENCES dw.DimDate(SaleDate),
    StoreKey int NOT NULL REFERENCES dw.DimStore(StoreKey),
    ProductKey int NOT NULL REFERENCES dw.DimProduct(ProductKey),
    UnitsSold int NOT NULL CHECK (UnitsSold >= 0),
    UnitPrice decimal(12,2) NOT NULL CHECK (UnitPrice >= 0),
    DiscountPct decimal(5,2) NOT NULL CHECK (DiscountPct BETWEEN 0 AND 100),
    GrossSales AS CONVERT(decimal(24,2), UnitsSold * UnitPrice) PERSISTED,
    PRIMARY KEY (SaleDate, StoreKey, ProductKey)
);
IF OBJECT_ID(N'dw.FactInventory', N'U') IS NULL
CREATE TABLE dw.FactInventory (
    SaleDate date NOT NULL REFERENCES dw.DimDate(SaleDate),
    StoreKey int NOT NULL REFERENCES dw.DimStore(StoreKey),
    ProductKey int NOT NULL REFERENCES dw.DimProduct(ProductKey),
    InventoryLevel int NOT NULL CHECK (InventoryLevel >= 0),
    UnitsOrdered int NOT NULL CHECK (UnitsOrdered >= 0),
    PRIMARY KEY (SaleDate, StoreKey, ProductKey)
);


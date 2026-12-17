"""Aggregate filtered retail records for the report."""


def sales_trend(daily, frequency):
    return (
        daily.assign(Period=daily["SaleDate"].dt.to_period(frequency).dt.start_time)
        .groupby("Period")["UnitsSold"].sum()
    )


def sales_matrix(daily):
    return daily.pivot_table(
        index="StoreId", columns="Category", values="UnitsSold", aggfunc="sum", fill_value=0
    )


def inventory_summary(daily, low_stock):
    return (
        daily.assign(LowStock=low_stock)
        .groupby(["StoreId", "ProductId"], as_index=False)
        .agg(
            DaysRecorded=("SaleDate", "nunique"),
            AverageUnitsSoldPerDay=("UnitsSold", "mean"),
            LowStockDays=("LowStock", "sum"),
            AverageStockLevel=("InventoryLevel", "mean"),
            UnitsOrdered=("UnitsOrdered", "sum"),
        )
        .sort_values("LowStockDays", ascending=False)
    )

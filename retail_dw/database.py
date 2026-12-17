"""Read the daily retail dataset from SQL Server."""

import pandas as pd
import pyodbc


def load_daily(server, driver):
    connection = pyodbc.connect(
        f"DRIVER={{{driver}}};SERVER={server};DATABASE=RetailInventoryDW;"
        "Trusted_Connection=yes;TrustServerCertificate=yes;",
        timeout=5,
    )
    try:
        cursor = connection.cursor()
        cursor.execute(
            """
            SELECT SaleDate, StoreId, Category, ProductId, UnitsSold,
                   GrossSales, InventoryLevel, UnitsOrdered
            FROM dw.vDailyRetail
            """
        )
        columns = [description[0] for description in cursor.description]
        daily = pd.DataFrame.from_records(
            [tuple(row) for row in cursor], columns=columns
        )
    finally:
        connection.close()

    daily["SaleDate"] = pd.to_datetime(daily["SaleDate"])
    daily["GrossSales"] = daily["GrossSales"].astype(float)
    return daily

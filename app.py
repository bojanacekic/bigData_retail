"""Interactive OLAP report for the SQL Server retail warehouse."""

import os

import pandas as pd
import pyodbc
import streamlit as st

from retail_dw.analytics import inventory_summary, sales_matrix, sales_trend
from retail_dw.database import load_daily

st.set_page_config(page_title="Sales and Inventory", layout="wide")
st.title("Sales and Inventory")


load_daily_cached = st.cache_data(ttl=60)(load_daily)
server = os.getenv("RETAIL_SQL_SERVER", r".\SQLEXPRESS")
driver = os.getenv("RETAIL_SQL_DRIVER", "ODBC Driver 17 for SQL Server")

try:
    daily = load_daily_cached(server, driver)
except pyodbc.Error as error:
    st.error(f"Could not connect to the data warehouse ({server}). Check the SQL Server instance and setup scripts.")
    st.code(str(error))
    st.stop()

if daily.empty:
    st.info("Load data into the warehouse and refresh this page.")
    st.stop()

start = daily["SaleDate"].min().date()
end = daily["SaleDate"].max().date()
dates = st.sidebar.date_input("Date range", value=(start, end), min_value=start, max_value=end)
if len(dates) != 2:
    st.info("Select a start and end date.")
    st.stop()

selected = daily[daily["SaleDate"].between(pd.Timestamp(dates[0]), pd.Timestamp(dates[1]))]
for field, label in [
    ("StoreId", "Stores"),
    ("Category", "Categories"),
    ("ProductId", "Products"),
]:
    values = st.sidebar.multiselect(label, sorted(selected[field].unique()))
    if values:
        selected = selected[selected[field].isin(values)]

if selected.empty:
    st.info("No records match the selected filters.")
    st.stop()

threshold = st.sidebar.number_input("Low-stock threshold (units)", min_value=0, value=75)
low_stock = selected["InventoryLevel"].le(threshold)
units, gross, stock = st.columns(3)
units.metric("Units sold", f"{selected['UnitsSold'].sum():,}")
gross.metric("Sales value at listed prices", f"{selected['GrossSales'].sum():,.2f}")
stock.metric("Low-stock days across products and stores", f"{low_stock.sum():,}")

st.subheader("Sales trend")
period = st.radio("Group by", ["Quarter", "Month", "Day"], horizontal=True)
frequency = {"Quarter": "Q", "Month": "M", "Day": "D"}[period]
st.line_chart(sales_trend(selected, frequency).rename("Units sold"))

st.subheader("Sales by store and category")
matrix = sales_matrix(selected).rename_axis(index="Store", columns="Category")
st.dataframe(matrix.T if st.checkbox("Swap rows and columns") else matrix)

st.subheader("Inventory by product")
st.dataframe(
    inventory_summary(selected, low_stock),
    hide_index=True,
    column_config={
        "StoreId": "Store",
        "ProductId": "Product",
        "DaysRecorded": "Days recorded",
        "AverageUnitsSoldPerDay": st.column_config.NumberColumn(
            "Average units sold per day", format="%.2f"
        ),
        "LowStockDays": "Low-stock days",
        "AverageStockLevel": st.column_config.NumberColumn("Average stock level", format="%.2f"),
        "UnitsOrdered": "Units ordered",
    },
)


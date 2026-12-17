# Analiza prodaje i zaliha u maloprodaji

Streamlit aplikacija prikazuje prodaju i stanje zaliha po periodu, prodavnici, kategoriji i artiklu. Korisnik bira prag niske zalihe. Podaci iz sintetičkog skupa Retail Store Inventory Forecasting učitavaju se u skladište na SQL Serveru.

## Pokretanje

Potrebni su Python, SQL Server 2017 ili noviji, SSMS i ODBC Driver 17 for SQL Server.

1. Iz foldera projekta instaliraj Python biblioteke:

```powershell
python -m pip install -r requirements.txt
```

2. Ako već nemaš CSV, pokreni `python download_data.py`. Skripta preuzima podatke sa Kaggle-a i ispisuje putanju do fajla. U `sql/02_import_csv.sql` upiši putanju do CSV-a u folderu koji SQL Server može da čita.
3. U SSMS-u se poveži na `.\SQLEXPRESS` uz Windows autentifikaciju. Redom izvrši `sql/01_setup.sql`, `sql/02_import_csv.sql`, `sql/03_etl.sql` i `sql/04_olap.sql`.
4. Iz foldera projekta pokreni aplikaciju:

```powershell
python -m streamlit run app.py
```


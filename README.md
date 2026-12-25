# Sales Analytics Dashboard (SQL + Excel + Power BI)

Sample fashion-retail dataset (150 customers, 847 orders, 12 products, 337 days of web sessions, as of 03 Dec 2026).

| Folder | What it is |
|---|---|
| `sql/` | MySQL 8 schema, seed data and one query per dashboard tile. Run 01, then 02, then 03. |
| `data/` | CSV exports of the same data (for Excel and Power BI). |
| `excel/Sales_Dashboard.xlsx` | Formula-driven dashboard. Change the yellow as-of date and everything updates. |
| `powerbi/` | Theme (`atelier-theme.json`), DAX measures (`measures.dax`) and the step-by-step `POWERBI_GUIDE.md`. |

KPI definitions (identical in SQL, Excel and DAX): 30-day windows ending on the as-of date; cancelled orders excluded
from sales; open orders = Processing, Paid or Shipped; conversion = orders / web sessions;
retention = customers with 2+ orders / customers with 1+ orders.

The data was generated for practice. Replace the CSVs or the SQL tables with real data to use it for real.

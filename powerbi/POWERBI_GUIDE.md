# Power BI build guide

I can't create a `.pbix` file from here, so this guide plus `atelier-theme.json` and `measures.dax` get you
to a dashboard matching the reference design in about 45 minutes. Use **Power BI Desktop** (free, Windows).

## 1. Load the data (use CSV, it is the simplest)
1. Home > Get data > Text/CSV. Load these five files from the `data` folder:
   `sales_fact.csv`, `orders.csv`, `customers.csv`, `products.csv`, `web_sessions.csv`.
   (Skip `orders_raw.csv` and `order_items.csv`. They are the normalised copies for SQL.)
2. In Transform data, check the types: `order_date`, `signup_date`, `session_date` = **Date**;
   `revenue`, `cost`, `profit`, `unit_price`, `order_total` = **Fixed decimal number**.
3. Close & Apply.

**Using MySQL instead?** Get data > MySQL database (needs MySQL Connector/NET). Server `localhost`,
database `sales_analytics`. Import the views `vw_sales_fact` and `vw_orders` (rename them `sales_fact` and `orders`
so the measures work), plus the tables `customers`, `products`, `web_sessions`.

## 2. Date table and model
1. Modeling > New table: paste the **Date** table from `measures.dax`. Right-click it > Mark as date table.
2. Model view, create these relationships (many-to-one, single direction):

| From (many) | To (one) | Active? |
|---|---|---|
| sales_fact[order_date] | Date[Date] | Yes |
| orders[order_date] | Date[Date] | Yes |
| web_sessions[session_date] | Date[Date] | Yes |
| customers[signup_date] | Date[Date] | **No (inactive)** |
| sales_fact[customer_id] | customers[customer_id] | Yes |
| orders[customer_id] | customers[customer_id] | Yes |
| sales_fact[product_id] | products[product_id] | Yes |

3. Sort `Date[Month]` by `Month No` and `Date[Weekday]` by `Weekday No` (Column tools > Sort by column).

## 3. Measures and theme
1. Paste every measure from `measures.dax` (Modeling > New measure). Put them in a table called `_Measures` if you like.
2. View > Themes > Browse for themes > pick `atelier-theme.json`. This applies the beige page, cream rounded cards,
   gold data colours and Georgia headings.

## 4. Page layout (16:9, 1280 x 720)
Page format: Format pane > Canvas settings > Type = Custom, Width 1280, Height 720.
Set each visual's position under Format > General > Properties (X, Y, Width, Height).

| Area in the reference | Visual | Fields | X, Y, W, H |
|---|---|---|---|
| Title "Overview" | Text box | Overview (Georgia 28) | 24, 16, 400, 48 |
| As-of date | Card | `As Of Date` | 1060, 20, 196, 44 |
| Total Sales | Card (new) | `Sales 30D`; add `Sales Growth Label` in the subtitle | 24, 80, 220, 110 |
| New Customers | Card (new) | `New Customers 30D`, growth `New Customers Growth %` | 256, 80, 220, 110 |
| Open Orders | Card | `Open Orders` | 24, 202, 220, 110 |
| Conversion Rate | Card | `Conversion Rate` | 256, 202, 220, 110 |
| Best-Selling Products | Clustered bar or Table | Axis/rows: `products[product_name]`; values `Units 30D`, `Sales 30D`; Filters: **Top N = 5** by `Units 30D` | 488, 80, 480, 232 |
| Customer Insights | Gauge + Card | Gauge value `Retention Rate` (max 1); Card `Customers With Orders` | 980, 80, 276, 130 |
| Top Locations | Filled map or bar | Location `customers[city]`, size `Sales 30D`; Top N = 3 | 980, 220, 276, 92 |
| Order Overview | Line chart | X `Date[Week Start]` (or `Date[Weekday]`), Y `Revenue`; turn on smoothing and tooltips | 24, 328, 440, 376 |
| Recent Orders | Table | `orders[customer_name]`, `main_product`, `order_total`, `status`; Top N = 5 by `order_date` | 476, 328, 480, 376 |
| Inventory Snapshot | Clustered column | X `products[product_name]`; Y `stock_qty`, `reorder_level`; card `Low Stock Label` | 968, 328, 288, 376 |
| Filters | Slicer | `Date[Month]`, `customers[city]` | optional, small row under the title |

## 5. Finishing touches
- **Status pills** in the orders table: Format > Cell elements > Background colour > Rules on `status`
  (Paid green `#D5EFDD`, Shipped blue `#D9E6F7`, Processing amber `#FBE8C4`, Delivered grey `#E4E0D6`, Cancelled red `#F6D5D1`).
- **Growth colour**: Card > Callout value > Font colour > fx > Field value > `Growth Colour`.
- **Remove clutter**: turn off the visual headers and axis titles, keep gridlines very light.
- **Page background**: already beige from the theme. If a visual looks white, Format > Effects > Background.
- Check numbers against the Excel dashboard (same sample data, as-of 03 Dec 2026): Total Sales **$44,410**,
  New Customers **42**, Open Orders **31**, Conversion **3.5%**, Retention **72.2%**.

## 6. Publish (optional)
Home > Publish to your Power BI workspace, then use Pin to dashboard or Share. Schedule refresh needs a gateway
for local CSV/MySQL sources.

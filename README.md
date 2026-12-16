# MetroEats | Delivered sales in 2024

Bohan Zhang | ALY6600 | Final Project

Should MetroEats increase capacity based on the August sales peak? Before using that peak as a demand forecast, operations should verify a small set of unusually large orders. Just 52 of 4,039 delivered lines account for $71,296.83 of $150,019.10 in gross sales. Their recorded quantity is exactly 99. Removing those lines for comparison leaves $78,722.27. The original amounts remain in the warehouse.

![Power BI overview](evidence/Overview.jpg)

## Rebuild from a clean checkout

Use Windows, Git, Python 3.11 and Power BI Desktop with project support. The private repository requires read access. The supplied ZIP also works. Extract it and start at the Python step in the directory containing dbt_project.yml. Run these commands in PowerShell.

~~~powershell
git clone --branch milestone-4 https://github.com/BohanZhang7/metroeats-milestone-3.git MetroEats
cd MetroEats
py -3.11 -m venv .venv
& ./.venv/Scripts/python.exe -m pip install -r requirements.txt
$dbt = './.venv/Scripts/dbt.exe'
& $dbt seed --profiles-dir .
& $dbt build --profiles-dir .
& $dbt run --profiles-dir .
& $dbt test --profiles-dir .
& ./.venv/Scripts/python.exe build_dashboard.py
& ./.venv/Scripts/python.exe verify.py
& $dbt docs generate --profiles-dir .
& $dbt docs serve --profiles-dir .
~~~

The last command starts the local documentation site. Open fct_order_lines and expand the lineage graph. Stop the server with Ctrl C. No cloud database, API keys or additional dbt packages are required. Close any writers to metroeats.duckdb before rebuilding.

Open dashboard/MetroEats.pbip in Power BI Desktop. Choose Refresh now, then Apply changes if prompted. A first open can show empty cards until refresh. The builder writes the absolute StarFolder parameter for this checkout and regenerates the report definition. Close Power BI before rebuilding and keep any manual edits in a separate copy. For a moved checkout, rerun the builder or edit StarFolder to point to dashboard/star. The report imports a projection of four dbt marts. Refresh the exports before refreshing Power BI. No raw CSV connects to the visuals.

## From profiling to a sales mart

The course supplied five MetroEats CSV files. Orders contain repeating basket details, so counting rows as orders would report 5,011 orders across the full extract instead of 2,600. Milestone 2 separated headers from lines and compared results against a flat table. The comparison queries agreed for 120 monthly cuisine rows, nine cities and three vehicle types. The project history folder contains the original reports and the Milestone 3 design decisions.

The four projected seeds provide orders at line grain, customers by customer ID, restaurants by restaurant ID and menu items by item ID. They omit direct contact fields. Drivers supported the earlier cancellation analysis and are outside this sales model. The original row position was added before loading. Reordering a new extract would require a durable source line ID.

## Model and lineage

dbt loads seeds into main_raw. Staging views read the four declared sources, trim text, normalize status and cast dates, IDs and currency. The intermediate view preserves the price and quantity on each line, derives the order date and flags quantity 99. The main schema contains five physical mart tables.

![dbt lineage](evidence/dbt_DAG.png)

One fct_order_lines row represents one source order line. The extract label and source row form the line key. Order ID is a degenerate dimension that groups items in a basket. Gross amount and quantity add across lines. Count distinct orders within each filter and recompute ratios from sums. Adding category order counts can count the same basket twice. A tip belongs at order grain.

- dim_date uses a fixed calendar key and covers 2024 and 2025. Month number controls the display order.
- dim_restaurant supplies cuisine and store identity. dim_menu_item supplies category and price band. Their namespaced keys use source IDs. Rebuilding refreshes descriptive values in place, so earlier labels can change.
- stg_customers feeds snap_customer, then dim_customer. The Type 2 check strategy tracks city, state, ZIP and loyalty tier by customer ID. A change closes the old version and creates a new version with a separate key. Preserve the database across builds to keep history.
- The fact joins the version active at order time. All extract orders predate the first observation. They retain source customer IDs and use the Unknown version. A current loyalty tier would misstate historical sales by tier. The dashboard therefore uses restaurant cuisine.

The reference DDL in sql is for an empty scratch schema. dbt creates the working tables itself. The three analytical queries cover restaurant rankings, monthly changes and category leaders. verify.py executes them and writes the full results to evidence.

## Checks and expected results

The initial build completed 37 resources including four seeds, ten models, one snapshot and 22 tests. The separate run passed ten models and the test command passed all 22 checks. See evidence for logs and models/marts/marts.yml for test rationale.

Unique keys prevent sales multiplication. Missing keys and failed relationships can drop lines from grouped reports. Accepted status values protect the delivered filter. Custom SQL checks line math, positive quantity, the flag, source counts and overlapping customer versions. These checks cannot prove a large purchase is genuine. The separate verification script compares the Power BI inputs with the frozen mart and checks the filtered totals.

## Reading the dashboard

The page covers delivered orders in calendar 2024. The extract also includes 2025 records. Reported gross uses line totals before discounts. There are 618 delivered lines with missing discounts in 2024, so gross cannot establish net revenue. Without 99 removes only flagged lines. The order card counts every delivered basket in the selected cuisine. The flagged share divides flagged gross by reported gross.

1. When did unusually large lines affect sales? August reached $19,607.49. The comparison line shows a much smaller peak, so check the underlying orders before expanding capacity.
2. Which cuisines lead after exclusion? Salads remains first at $8,976.10. Sushi moves ahead of BBQ. Scroll the cuisine chart to inspect all ten groups.
3. Which categories need review first? Dessert accounts for $36,421.11 of flagged sales across 24 lines. Check those receipts against source quantities and confirm bulk purchases with restaurants before changing the forecast.

Select salads in the cuisine slicer. All three charts update and the cards show 240 orders, $21,113.50 reported and $8,976.10 without flagged lines. Select it again to reset to 2,113 orders. See the [filtered view](evidence/Salads.jpg). The difference measures sensitivity. A genuine bulk purchase remains a valid sale.

The SQL files under history preserve earlier source profiling and BigQuery work. They refer to the original course environment and are outside the local rebuild. Run only the commands above for the capstone.

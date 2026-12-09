# MetroEats | Milestone 3

Order-line star schema for the MetroEats delivery marketplace. Built with dbt Core 1.10 and DuckDB. The four seed files are projections of the supplied CSVs. They omit contact details and fields outside this star. The raw orders projection adds the original CSV row ordinal before loading.

## Rebuild on Windows

Run from this dbt project folder using Python 3.11.

```powershell
py -3.11 -m venv .venv
& ./.venv/Scripts/python.exe -m pip install -r requirements.txt
$dbt = './.venv/Scripts/dbt.exe'
& $dbt seed --profiles-dir .
& $dbt build --profiles-dir .
& $dbt run --profiles-dir .
& $dbt test --profiles-dir .
& $dbt docs generate --profiles-dir .
& $dbt docs serve --profiles-dir .
```

Seed first because staging uses source() rather than ref() on the raw tables. Build orders the snapshot and dependent models. Keep the local DuckDB database between snapshots to retain the customer change history.

## Model choices

- One order line per fact row. Order ID is the basket identifier. Source row ordinal pertains to this frozen extract.
- Gross sales use line total before discounts. Delivered reports filter by order status. Tips belong in a separate order-grain fact.
- Snapshot checks customer city, state, ZIP and loyalty tier. Its timestamps record when changes were observed. All historical orders in this extract predate the first snapshot. They use the Unknown customer key and preserve the original customer ID.
- The restaurant and item keys use namespaced source IDs. The date key uses YYYYMMDD. The customer key identifies an individual observed version.
- See models/marts/marts.yml for test annotations.

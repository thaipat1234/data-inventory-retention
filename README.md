# Data Inventory & Retention Pipeline

A Databricks batch pipeline that turns an Excel inventory into queryable Delta tables and a dashboard. It shows what each business unit inventories, which systems hold those records, and which retention policies need review.

**Stack** · Databricks, Unity Catalog Volumes, PySpark, Delta Lake, Lakeflow Jobs, AI/BI Dashboards

## Dashboard demo

![Dashboard showing inventory by division, inventory by system, and retention by medium and policy using synthetic data](assets/dashboard-demo.png)

The demo contains 12 synthetic inventory items, 16 item–system pairs, and 24 item–medium pairs.

To recreate the demo tables, import [the SQL notebook](05_portfolio_demo.sql) into Databricks and run its cells in order. It uses the `workspace` catalog by default and writes to the `inventory_portfolio_demo` schema. If your workspace uses a different catalog, update the SQL references before running. The last cell checks the three totals shown above.

## Pipeline

```text
Excel in a Unity Catalog Volume
  → Bronze: source rows and file lineage
  → Silver: inventory, item–system pairs, and retention policies
  → Gold: division, system, and retention summaries
  → AI/BI Dashboard
```

| Layer | Tables | What it does |
| --- | --- | --- |
| Bronze | `bronze_inventory` | Captures the Excel values, sheet name, row number, and file hash for traceability. Checks that document names have been replaced with codes before writing. |
| Silver | `silver_inventory`, `silver_inventory_system`, `silver_retention` | Cleans text, flags repeated business IDs, splits multi-system entries into distinct item–system pairs, and creates one retention row per item and storage medium. |
| Gold | `gold_inventory_by_division`, `gold_inventory_by_system`, `gold_retention_summary` | Aggregates inventory by division and classification, by system, and by division, medium, and policy class. |

## Design decisions

- **Traceable row identity.** The file hash and Excel row number identify each source record within a snapshot. Repeated business IDs are flagged for review so each source row remains available.
- **Explicit counting grain.** An item can belong to several systems, so system totals count item–system pairs. The retention summary counts item–medium pairs.
- **Conservative retention parsing.** Fixed durations are parsed into years and an optional start event. Missing or unrecognized current values are flagged for review, with previous values and reasons retained as context. Calculating a disposition date would require the date of the start event.
- **Repeatable snapshots.** Delta tables are replaced on each batch run. A same-file rerun was checked against the previous Delta versions.

## Validation and operations

- Reconciled source and output row counts and checked for missing, unexpected, or duplicate item–medium pairs.
- Reran the same input and compared key sets and multiplicities across all seven tables, then compared each aggregate group and its count across the three Gold tables.
- Verified that the scheduled Lakeflow Job ran all three notebooks in dependency order. Tested failure email delivery with a separate test job.
- Built three Gold-backed charts and tested a division filter across the division and retention charts. Published the dashboard with individual data permissions and verified that a signed-out session could not open it.

## Portfolio data

The implementation was tested in a private workspace. A public demo should use synthetic Excel rows that preserve the same column structure and cover repeated IDs, multi-system entries, missing retention values, and durations tied to a start event. Use synthetic inputs and outputs for screenshots, charts, and examples.

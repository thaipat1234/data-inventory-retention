# Data Inventory & Retention Pipeline

I built a daily Databricks pipeline that turns an Excel inventory into a dashboard showing what data each division holds, which systems store it, and which retention policies need review.

**[Run the SQL demo](05_portfolio_demo.sql)** to recreate the three Gold tables behind the dashboard using synthetic data. The source workbook and PySpark notebooks are kept private.

## Reading the dashboard

![Demo dashboard showing four items per division, inventory counts by system, and paper and electronic retention policies](assets/dashboard-demo.png)

The same **12 inventory items** produce three different totals. For example, `DEMO-001` belongs to one division, appears in both Demo Portal and Demo Drive, and has a separate retention policy for each storage medium.

| Dashboard view | What counts once | Demo total |
| --- | --- | ---: |
| Inventory by division | Each inventory item, grouped by division and confidentiality level | 12 |
| Inventory by system | Each distinct pairing of an item and a system | 16 |
| Retention by medium and policy | Each item assessed for paper and electronic storage separately | 24 |

Five of the 24 retention assessments need review. Three concern electronic records and two concern paper records.

## Reproduce the demo in Databricks

1. Import [the SQL notebook](05_portfolio_demo.sql) and select compute that can run Databricks SQL.
2. Choose a catalog where you can create a schema and tables. The notebook uses `workspace` by default. If needed, replace the `workspace.` prefix throughout the notebook.
3. Run the cells in order. The notebook creates the `inventory_portfolio_demo` schema and creates or replaces four Delta tables in it, including the synthetic input table.
4. Compare `total` with `expected` in the last cell. The division, system, and retention rows should return **12**, **16**, and **24**, respectively.

To rebuild the charts in an AI/BI dashboard, add each Gold table as a dataset and use the following bar chart settings.

| Gold table | Category | Measure | Stack by |
| --- | --- | --- | --- |
| `gold_inventory_by_division` | `division` | `SUM(inventory_count)` | `classification` |
| `gold_inventory_by_system` | `system_name` | `SUM(inventory_count)` | — |
| `gold_retention_summary` | `medium` | `SUM(retention_count)` | `policy_class` |

## How the full pipeline works

A daily Lakeflow Job runs three PySpark notebooks in sequence. Each task starts after the previous task succeeds and writes a new snapshot to Delta Lake.

| Stage | Processing | Output |
| --- | --- | --- |
| Bronze | Read the workbook from a Unity Catalog volume, check that document names have been replaced with codes, and capture the file hash, sheet name, and source row. | One row per inventory entry |
| Silver | Clean text, flag repeated IDs, split system lists, and classify retention rules. | Three tables for items, system membership, and retention |
| Gold | Aggregate the Silver tables and reconcile each summary against its source. | Three reporting tables for the dashboard |

### Handling ambiguous records

**Repeated IDs.** Two rows can share a business ID. The pipeline flags both and uses the file hash plus the Excel row number to trace each record within a single-sheet snapshot.

**Incomplete policies.** A rule such as “five years after the project closes” supplies a duration and a start event. The actual closure date is still needed to calculate a deadline. When the current rule is missing or unclear, the pipeline flags it for review and preserves earlier values and notes as context.

### What I verified

- **Coverage** — Every inventory item had exactly one paper assessment and one electronic assessment, including cases where no paper copy existed.
- **Repeatability** — After rerunning the same workbook, I compared each key and its occurrence count across all seven Delta tables. Every key count and every Gold group total matched the previous version.
- **Operations** — I confirmed that the scheduled job completed in order and tested failure emails with a separate job that deliberately failed.

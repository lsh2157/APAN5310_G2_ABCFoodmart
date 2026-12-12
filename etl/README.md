# ETL, Data Generation, and Database Import

This folder contains the two Jupyter notebooks used to prepare the ABC Foodmart dataset and a Python script used to load the prepared CSV files into PostgreSQL.

## Files

### `ABC_Foodmart_ETL.ipynb` — Source data preparation

Extracts and transforms selected records from the public dunnhumby Complete Journey dataset. It prepares the core tables for stores, product categories, products, sales, and sale items. Employee records are generated synthetically to support the database relationships. The notebook also documents data cleaning, ID mapping, and validation/rejection reporting.

### `ABC_Foodmart_Synthetic_Data.ipynb` — Synthetic operational data

Uses the prepared core tables to generate the remaining operational tables needed by the 18-table ABC Foodmart database. These include store locations, suppliers, supplier-product relationships, employee shifts, inventory, product placements, purchase orders, deliveries, inventory movements, and operating expenses.

The notebook uses `replenishment` as the inventory movement type for received deliveries, consistent with the allowed movement types in the PostgreSQL schema.

### `import_abc_foodmart.py` — PostgreSQL data import

Loads the 18 prepared CSV files into the `abc_foodmart` PostgreSQL schema using PostgreSQL's `COPY` command. It follows the table dependency order, checks that the destination tables are empty to avoid duplicate imports, temporarily disables user-defined triggers during the historical data load, and runs eight validation queries before committing. If a validation check fails, the transaction is rolled back.

The script also converts a legacy `delivery` movement label to `replenishment` during import, if that value is present in the input CSV. It prompts for the PostgreSQL password rather than storing it in the script.

## Suggested workflow

1. Run `ABC_Foodmart_ETL.ipynb` to prepare the source-derived core tables.
2. Run `ABC_Foodmart_Synthetic_Data.ipynb` using the outputs from the first notebook to generate the remaining operational tables.
3. Download or place all 18 final CSV files in the input folders expected by the import script: `abc_foodmart_output/` and `ABC_Foodmart_12_Synthetic_Tables/`.
4. Create the PostgreSQL database and execute the schema in the `sql/` folder.
5. Install the Python dependency `psycopg2` (for example, `psycopg2-binary`) and review the connection settings near the top of `import_abc_foodmart.py`. The current defaults are localhost, port 5433, database `abc_foodmart_checkpoint4`, and user `postgres`; adjust them to match your PostgreSQL setup.
6. Run `python import_abc_foodmart.py` from the directory containing the expected input folders.

The import script expects all 18 CSV files and an empty set of destination tables. Review its input paths and database connection settings before running it. The complete prepared dataset is linked from [data/README.md](../data/README.md).

## Data limitations

The source dataset does not provide all operational information required by the database. Store details and several operational records are synthetic. These records are intended for database and analytical demonstration, not as verified real-world supplier or store records. Product names and estimated cost/profitability values also rely on constructed classifications and assumptions documented in the project report.

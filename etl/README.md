# ETL and Data Generation

This folder contains the two Jupyter notebooks used to prepare the ABC Foodmart dataset.

## Notebooks

### `ABC_Foodmart_ETL.ipynb`

Extracts and transforms selected records from the public dunnhumby Complete Journey dataset. It prepares the core source-derived tables, including stores, employees, product categories, products, sales, and sale items. The notebook also documents data cleaning, ID mapping, and validation/rejection reporting.

### `ABC_Foodmart_Synthetic_Data.ipynb`

Uses the prepared core tables to generate the remaining operational tables needed by the 18-table ABC Foodmart database. These include store locations, suppliers, supplier-product relationships, employee shifts, inventory, product placements, purchase orders, deliveries, inventory movements, and operating expenses.

The synthetic notebook uses **`replenishment`** as the inventory movement type for received deliveries, consistent with the allowed movement types in the PostgreSQL schema.

## Running the notebooks

Run the real-data ETL notebook first. Then provide its generated output ZIP/files as the input to the synthetic-data notebook. The notebooks use Python with pandas and NumPy; review the input/output paths near the beginning of each notebook and adjust them for your environment.

The complete prepared set of 18 CSV tables is linked from [data/README.md](../data/README.md). The notebooks document how the data was created and validated.

## Data limitations

The source dataset does not provide all operational information required by the database. Store details and several operational records are synthetic. These records are intended for database and analytical demonstration, not as verified real-world supplier or store records.

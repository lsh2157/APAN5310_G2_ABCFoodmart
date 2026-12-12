# SQL Files

This folder contains the PostgreSQL database definition and the SQL analyses developed for the ABC Foodmart project.

## Files

- **`ABC_Foodmart_Schema.sql`** – Creates the `abc_foodmart` schema and its 18 tables, primary and foreign keys, constraints, trigger functions, triggers, and supporting indexes.
- **`ABC_Foodmart_Final_Analytical_Queries.sql`** – Contains the SQL queries used to examine store sales and profitability, sales trends, product performance, inventory, suppliers, customer baskets, and other business questions.

## Suggested use

1. Open the schema file in pgAdmin or another PostgreSQL client and execute it to create the database objects.
2. Load the prepared CSV tables, following the foreign-key dependency order described in the ETL/data documentation.
3. Set the search path to `abc_foodmart` if needed, then run the analytical query file.

The schema includes triggers that enforce operational rules and can affect data loading. Follow the project's documented CSV-loading procedure when importing historical/pre-generated data so that trigger actions do not unintentionally duplicate inventory changes.

See the project report for the analytical questions, methodology, and interpretation of results.

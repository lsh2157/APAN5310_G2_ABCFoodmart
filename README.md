# ABC Foodmart Database Project

**Course:** APAN5310 – SQL & Relational Databases  
**Group:** 2  
**Team:** Angela Yu, Lillian Ho, and Sarvenaz Chafik

## Project overview

ABC Foodmart is a relational database project that models the operations of a multi-store grocery retailer. The project brings together relational database design, data extraction and transformation (ETL), synthetic operational data generation, SQL-based business analysis, and a Metabase dashboard.

The PostgreSQL database contains **18 related tables** covering stores, employees, products, inventory, suppliers, purchasing, deliveries, sales, and operating expenses.

## Repository contents

- **[sql/](sql/)** – PostgreSQL schema and analytical SQL queries.
- **[etl/](etl/)** – Jupyter notebooks for preparing source data and generating synthetic operational data.
- **[data/](data/)** – Source data references, validation reports, and a link to the complete prepared dataset.
- **[docs/](docs/)** – Entity-relationship diagram and Lucidchart reference.
- **[dashboard/](dashboard/)** – Metabase dashboard screenshots.

## Data

The project uses the public dunnhumby Complete Journey dataset as the source for product and transaction information. Additional operational records are synthetically generated to support the database model and analyses. See [data/README.md](data/README.md) for the complete dataset link and data notes.

## Getting started

1. Review the PostgreSQL schema in [sql/](sql/).
2. Review the notebooks in [etl/](etl/) to understand the extraction, transformation, and synthetic data generation workflow.
3. Download the prepared CSV dataset using the link in [data/README.md](data/README.md).
4. Load the tables into PostgreSQL in an order that respects the foreign-key dependencies.
5. Run the analytical queries in the SQL folder against the populated database.
6. Review the dashboard screenshots in [dashboard/](dashboard/).

**Note:** Some operational data and assumptions are synthetic. Product names and estimated cost/profitability fields should be interpreted in light of the methodology documented in the project report and ETL notebooks.

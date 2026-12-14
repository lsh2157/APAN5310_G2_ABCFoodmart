# Data

The ABC Foodmart database contains **18 CSV tables**, corresponding to the 18 tables in the PostgreSQL schema.

## Complete prepared dataset

[**Download the complete ABC Foodmart dataset (18 CSV files) from Google Drive**](https://drive.google.com/drive/folders/1wn1SDJtC1BWMSXmhdQC-yCblZ_kRNciS?usp=sharing)

The prepared dataset combines:
- **5 source-derived tables** extracted and transformed from the public dunnhumby Complete Journey dataset.
- **1 synthetic table**
- **12 synthetically generated operational tables** created to support the database model and analytical use cases.

Please make sure the Google Drive folder contains all 18 final table CSVs. Set its sharing permission to allow the intended project reviewers to view/download the files.

## Files in this repository

- `product.csv` and `transaction_data.csv.zip` – original source data files used in the ETL process.
- `etl_report.csv` and `generation_report.csv` – summary reports from the data preparation and synthetic data generation workflows.

The full prepared dataset is hosted on Google Drive rather than duplicated in this repository to avoid maintaining two copies of the larger CSV collection.

## Data provenance and limitations

The source-derived product and transaction data are based on dunnhumby Complete Journey. The additional store and operational records are synthetic. Some product names are constructed from source classifications, and certain cost/profitability measures are estimates for analytical demonstration. See the ETL notebooks and project report for methodology and assumptions.

# Duckberg Iceberg Demo — Summary

## 1. Setup

Configure AWS:

```bash
export AWS_PROFILE=personal-profile
```

Initialize the Iceberg catalog stored in S3:

```bash
uv run ice init --catalog s3://juhokerppola/catalog.json
```

Create the first table with (optional)

```bash
uv run ice commit tripdata --source data/yellow_tripdata_2023-01.parquet
```

Check the table metadata (optional, if table added)

```bash
uv run ice log
```

## Data Ingestion (Lambda)

S3 upload triggers Lambda

Lambda loads Parquet into memory (up to ~10GB max, table loaded to memory)

Ensures namespace and table exist

Appends data to the S3-backed Iceberg catalog

## Querying data

## Deploying the project

Run `make file --always-make` to create a zip file for terraform
Terraform configured with personal-profile:

```bash
terraform init
terraform apply
```

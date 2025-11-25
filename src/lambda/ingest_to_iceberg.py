import os
import boto3
import logging
import tempfile
import pyarrow.parquet as pq
from boringcatalog import BoringCatalog

# Set up logging
logger = logging.getLogger()
logger.setLevel(logging.INFO)

# Configure catalog
CATALOG_NAME = "mycat"
CATALOG_URI = "s3://juhokerppola/catalog/catalog.json"
NAMESPACE = "ice_default"
TABLE_NAME = "test_table"


def lambda_handler(event, context):
    logger.info("Received event: %s", event)

    # Parse S3 event
    s3_event = event["Records"][0]["s3"]
    bucket = s3_event["bucket"]["name"]
    key = s3_event["object"]["key"]
    logger.info("Triggered by S3 object: s3://%s/%s", bucket, key)

    # Prepare local download path
    local_path = os.path.join(tempfile.gettempdir(), os.path.basename(key))

    s3 = boto3.client("s3")
    logger.info("Downloading file to %s", local_path)
    s3.download_file(bucket, key, local_path)

    # Initialize catalog stored in S3
    logger.info("Initializing BoringCatalog from %s", CATALOG_URI)
    catalog = BoringCatalog(name=CATALOG_NAME, uri=CATALOG_URI)

    # Ensure namespace exists
    ensure_namespace(catalog, NAMESPACE)

    # Ensure table exists, infer schema from parquet
    ensure_table(catalog, NAMESPACE, TABLE_NAME, local_path)

    # Load Iceberg table
    full_name = f"{NAMESPACE}.{TABLE_NAME}"
    logger.info("Loading table %s", full_name)
    table = catalog.load_table(full_name)

    # Read parquet
    logger.info("Reading Parquet file %s", local_path)
    df = pq.read_table(local_path)
    logger.info("Read %d rows", df.num_rows)

    # Append to Iceberg
    logger.info("Appending rows to Iceberg table %s", full_name)
    table.append(df)
    logger.info("Append complete")

    return {"status": "ok", "written_rows": df.num_rows}


def ensure_namespace(catalog, namespace):
    """Create namespace if missing."""
    logger.info("Checking namespace: %s", namespace)
    try:
        catalog.load_namespace(namespace)
        logger.info("Namespace exists: %s", namespace)
    except Exception:
        logger.info("Namespace missing, creating: %s", namespace)
        catalog.create_namespace(namespace)


def ensure_table(catalog, namespace, table_name, sample_file):
    """Create table if missing. Schema inferred from sample Parquet."""
    full_name = f"{namespace}.{table_name}"
    logger.info("Checking table: %s", full_name)

    try:
        catalog.load_table(full_name)
        logger.info("Table exists: %s", full_name)
        return
    except Exception:
        logger.info("Table missing; will create: %s", full_name)

    # Infer schema
    logger.info("Inferring schema from sample file: %s", sample_file)
    df = pq.read_table(sample_file)
    schema = df.schema
    logger.info("Inferred schema: %s", schema)

    # Create table
    logger.info("Creating table %s", full_name)
    catalog.create_table(namespace, table_name, schema=schema)
    logger.info("Table created: %s", full_name)

import os
import sys

import pandas as pd
import requests
from google.cloud import bigquery

from ingest import download_month

PROJECT = os.environ["GCP_PROJECT"]
DATASET = "raw"
LOCATION = "EU"


def month_range(start: str, end: str):
    """Yield (year, month) from 'YYYY-MM' to 'YYYY-MM', inclusive."""
    for period in pd.period_range(start, end, freq="M"):
        yield period.year, period.month


def load_month(client: bigquery.Client, year: int, month: int) -> None:
    try:
        path = download_month(year, month)
    except requests.HTTPError as err:
        print(f"Skipping {year}-{month:02d}: {err}")
        return

    df = pd.read_csv(path, dtype=str)
    table_id = f"{PROJECT}.{DATASET}.trips_{year}_{month:02d}"

    # Delete + load (instead of append) makes the job idempotent: running it
    # twice gives the same result. It also resets the sandbox's 60-day expiry.
    client.delete_table(table_id, not_found_ok=True)
    job_config = bigquery.LoadJobConfig(
        schema=[bigquery.SchemaField(col, "STRING") for col in df.columns]
    )
    job = client.load_table_from_dataframe(df, table_id, job_config=job_config)
    job.result()  # wait for it to finish; raises if the load failed
    print(f"Loaded {len(df):,} rows into {table_id}")


def main(start: str, end: str) -> None:
    client = bigquery.Client(project=PROJECT, location=LOCATION)

    dataset = bigquery.Dataset(f"{PROJECT}.{DATASET}")
    dataset.location = LOCATION
    client.create_dataset(dataset, exists_ok=True)

    for year, month in month_range(start, end):
        load_month(client, year, month)


if __name__ == "__main__":
    def last_complete_month() -> str:
        return str(pd.Period(pd.Timestamp.today(), freq="M") - 1)


if __name__ == "__main__":
    # Usage:
    #   python src/load_bigquery.py                  -> 2025-06 up to last month (what the scheduled job runs)
    #   python src/load_bigquery.py 2026-01 2026-03  -> a specific range
    start = sys.argv[1] if len(sys.argv) > 1 else "2025-06"
    end = sys.argv[2] if len(sys.argv) > 2 else last_complete_month()
    main(start, end)
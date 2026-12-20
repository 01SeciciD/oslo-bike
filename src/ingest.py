"""Download monthly Oslo Bysykkel trip files."""
from pathlib import Path
import requests

BASE_URL = "https://data.urbansharing.com/oslobysykkel.no/trips/v1/{year}/{month:02d}.csv"
RAW_DIR = Path(__file__).resolve().parents[1] / "data" / "raw"


def download_month(year: int, month: int, overwrite: bool = False) -> Path:
    """Download one month of trips to data/raw/YYYY-MM.csv and return the path.

    Skips the download if the file already exists, so running it twice
    gives the same result (idempotent).
    """
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    out_path = RAW_DIR / f"{year}-{month:02d}.csv"

    if out_path.exists() and not overwrite:
        print(f"Already have {out_path.name}, skipping")
        return out_path

    url = BASE_URL.format(year=year, month=month)
    print(f"Downloading {url}")
    response = requests.get(url, timeout=60)
    response.raise_for_status()   # crash loudly on 404/500 instead of saving an error page
    out_path.write_bytes(response.content)
    print(f"Saved {out_path} ({len(response.content) / 1e6:.1f} MB)")
    return out_path


if __name__ == "__main__":
    download_month(2025, 6)
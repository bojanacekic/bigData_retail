"""Download the chosen Kaggle dataset and print its CSV path."""

from pathlib import Path

import kagglehub

DATASET = "anirudhchauhan/retail-store-inventory-forecasting-dataset"

if __name__ == "__main__":
    folder = Path(kagglehub.dataset_download(DATASET))
    candidates = sorted(folder.rglob("retail_store_inventory.csv"))

    if len(candidates) != 1:
        raise SystemExit(f"Expected one retail_store_inventory.csv in {folder}: {candidates}")

    print("CSV za uvoz:", candidates[0].resolve())

"""Unit tests for Divvy extraction functions."""

from io import BytesIO
from zipfile import ZipFile, BadZipFile

import pytest

from urban_mobility.ingestion.divvy import extract_divvy_csv


# Constantes de testing
CSV_NAME = "202610-divvy-tripdata.csv"

CSV_CONTENT = (
    b"ride_id,rideable_type,member_casual\n"
    b"00001,classic_bike,member\n"
    b"00002,electric_bike,casual\n"
)


# Helper reutilizable
def create_zip_bytes(files: dict[str, bytes]) -> bytes:
    """Create a synthetic ZIP archive in memory."""

    buffer = BytesIO()

    with ZipFile(buffer, mode="w") as archive:
        for filename, content in files.items():
            archive.writestr(filename, content)

    return buffer.getvalue()


# TC01 — Happy Path
def test_extract_valid_csv():
    # Arrange
    zip_bytes = create_zip_bytes({
        CSV_NAME: CSV_CONTENT
    })

    # Act
    result = extract_divvy_csv(zip_bytes, CSV_NAME)

    # Assert
    assert isinstance(result, bytes)
    assert result == CSV_CONTENT


# TC02 — Data preservation
def test_preserve_leading_zeros():
    zip_bytes = create_zip_bytes({
        CSV_NAME: CSV_CONTENT
    })

    result = extract_divvy_csv(zip_bytes, CSV_NAME)

    assert b"00001,classic_bike" in result


# TC03 — Missing CSV
def test_zip_without_csv():
    zip_bytes = create_zip_bytes({
        "readme.txt": b"No CSV available"
    })

    with pytest.raises(ValueError):
        extract_divvy_csv(zip_bytes, CSV_NAME)


# TC04 — Unexpected filename
def test_unexpected_csv_name():
    zip_bytes = create_zip_bytes({
        "unexpected.csv": CSV_CONTENT
    })

    with pytest.raises(ValueError):
        extract_divvy_csv(zip_bytes, CSV_NAME)


# TC05 — Multiple CSV files
def test_multiple_csv_files():
    zip_bytes = create_zip_bytes({
        CSV_NAME: CSV_CONTENT,
        "another.csv": CSV_CONTENT,
    })

    with pytest.raises(ValueError):
        extract_divvy_csv(zip_bytes, CSV_NAME)


# TC06 — Invalid ZIP
def test_corrupted_zip():
    zip_bytes = b"This is not a valid ZIP file"

    with pytest.raises(BadZipFile):
        extract_divvy_csv(zip_bytes, CSV_NAME)
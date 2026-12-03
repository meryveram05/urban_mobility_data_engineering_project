"""Extraction functions for Divvy Trip History."""

from io import BytesIO
from pathlib import PurePosixPath
from zipfile import ZipFile


def extract_divvy_csv(
    zip_bytes: bytes,
    expected_csv_name: str,
) -> bytes:
    """Extract the expected CSV from a Divvy ZIP archive.

    Ignore macOS metadata files.

    Raises:
        ValueError: If the archive does not contain
            exactly one valid CSV with the expected name.
    """

    with ZipFile(BytesIO(zip_bytes)) as archive:

        csv_members = [
            item
            for item in archive.infolist()
            if not item.is_dir()
            and item.filename.lower().endswith(".csv")
            and "__MACOSX" not in PurePosixPath(
                item.filename
            ).parts
            and not PurePosixPath(
                item.filename
            ).name.startswith("._")
        ]

        if (
            len(csv_members) != 1
            or csv_members[0].filename != expected_csv_name
        ):
            raise ValueError(
                f"Expected exactly one CSV named "
                f"{expected_csv_name!r}; found "
                f"{[item.filename for item in csv_members]}"
            )

        return archive.read(csv_members[0])
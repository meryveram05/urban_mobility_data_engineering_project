import hashlib
import json
import time

from datetime import datetime, timezone
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.error import HTTPError, URLError
from uuid import uuid4


REQUIRED_FEEDS = (
    "station_information",
    "station_status",
)


def download_json(url, attempts=3, timeout=30):
    """Download and validate a JSON response."""

    for attempt in range(1, attempts + 1):

        try:
            request = Request(
                url,
                headers={"Accept": "application/json"},
            )

            with urlopen(
                request,
                timeout=timeout,
            ) as response:

                content = response.read()

            captured_at = datetime.now(timezone.utc)

            document = json.loads(content)

            if not isinstance(document, dict):
                raise ValueError(
                    f"Invalid JSON root: {url}"
                )

            return content, document, captured_at

        except HTTPError as error:

            retryable = error.code in (
                429, 500, 502, 503, 504
            )

            if not retryable or attempt == attempts:
                raise

        except (URLError, TimeoutError):

            if attempt == attempts:
                raise

        time.sleep(2 ** attempt)


def discover_feeds(discovery_url):
    """Resolve GBFS feed URLs dynamically."""

    _, document, _ = download_json(discovery_url)

    feeds = {
        item["name"]: item["url"]
        for item in document["data"]["en"]["feeds"]
    }

    for feed_name in REQUIRED_FEEDS:

        if feed_name not in feeds:
            raise ValueError(
                f"Missing GBFS feed: {feed_name}"
            )

    return feeds


def capture_gbfs(settings, feed_names=REQUIRED_FEEDS):
    """Persist original GBFS snapshots and a manifest."""

    if not feed_names or not set(feed_names).issubset(
        REQUIRED_FEEDS
    ):
        raise ValueError("Invalid feed selection")

    started_at = datetime.now(timezone.utc)

    capture_id = (
        started_at.strftime("%Y%m%dT%H%M%SZ")
        + "_"
        + uuid4().hex
    )

    feeds = discover_feeds(
        settings.gbfs_discovery_url
    )

    capture_path = (
        Path(settings.landing_volume)
        / "gbfs"
        / f"capture_date={started_at:%Y-%m-%d}"
        / f"capture_id={capture_id}"
    )

    capture_path.mkdir(
        parents=True,
        exist_ok=False,
    )

    manifest = {
        "capture_id": capture_id,
        "capture_started_at_utc": started_at.isoformat(),
        "source": "gbfs",
        "contract_version": "1.0.0",
        "feeds": [],
    }

    for feed_name in feed_names:

        url = feeds[feed_name]

        content, document, captured_at = (
            download_json(url)
        )

        required_fields = {
            "data",
            "last_updated",
            "ttl",
            "version",
        }

        if not required_fields.issubset(document):
            raise ValueError(
                f"Invalid GBFS root: {feed_name}"
            )

        stations = document["data"]["stations"]

        if not isinstance(stations, list):
            raise ValueError(
                f"Invalid stations: {feed_name}"
            )

        if not stations or not all(
            isinstance(row, dict)
            for row in stations
        ):
            raise ValueError(
                f"Empty or invalid records: {feed_name}"
            )

        file_path = (
            capture_path / f"{feed_name}.json"
        )

        checksum = hashlib.sha256(
            content
        ).hexdigest()

        # Preserve original bytes
        file_path.write_bytes(content)

        # Verify persisted bytes
        saved_checksum = hashlib.sha256(
            file_path.read_bytes()
        ).hexdigest()

        if checksum != saved_checksum:
            raise IOError(
                f"Checksum mismatch: {feed_name}"
            )

        manifest["feeds"].append({
            "source_feed_name": feed_name,
            "source_url": url,
            "source_file_path": str(file_path),
            "captured_at_utc": captured_at.isoformat(),
            "source_last_updated_epoch": (
                document["last_updated"]
            ),
            "source_ttl_seconds": document["ttl"],
            "source_gbfs_version": document["version"],
            "source_sha256": checksum,
            "source_size_bytes": len(content),
            "record_count": len(stations),
        })

        print(
            f"{feed_name}: "
            f"{len(stations):,} records | "
            f"{len(content):,} bytes | SHA256 PASS"
        )

    manifest["completed_at_utc"] = (
        datetime.now(timezone.utc).isoformat()
    )

    manifest["status"] = "SUCCESS"

    # Publish manifest only after successful writes
    manifest_path = capture_path / "manifest.json"

    manifest_path.write_text(
        json.dumps(manifest, indent=2),
        encoding="utf-8",
    )

    persisted_manifest = json.loads(
        manifest_path.read_text(encoding="utf-8")
    )

    if persisted_manifest != manifest:
        raise IOError("Manifest verification failed")

    return manifest
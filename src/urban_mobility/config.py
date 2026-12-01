"""
Su responsabilidad será centralizar:
- Catálogo activo: urban_mobility_dev.
- Ruta lógica del Volume: /Volumes/urban_mobility_dev/landing/raw_files/.
- Endpoints de Divvy y GBFS.
- Ambiente: dev.
- Configuración independiente de AWS S3."""


"""Centralized configuration for Urban Mobility Intelligence."""

import os
from dataclasses import dataclass


@dataclass(frozen=True)
class Settings:
    environment: str
    catalog: str
    landing_volume: str
    divvy_base_url: str
    gbfs_discovery_url: str

    @classmethod
    def from_env(cls) -> "Settings":
        environment = os.getenv("UM_ENV", "dev")
        catalog = os.getenv("UM_CATALOG", "urban_mobility_dev")

        return cls(
            environment=environment,
            catalog=catalog,
            landing_volume=f"/Volumes/{catalog}/landing/raw_files",
            divvy_base_url=os.getenv(
                "UM_DIVVY_BASE_URL",
                "https://divvy-tripdata.s3.amazonaws.com",
            ),
            gbfs_discovery_url=os.getenv(
                "UM_GBFS_DISCOVERY_URL",
                "https://gbfs.lyft.com/gbfs/1.1/chi/gbfs.json",
            ),
        )

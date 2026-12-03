WITH status AS (

    SELECT
        *

    FROM {{ ref('station_status') }}

    WHERE is_valid

),

station_versions AS (

    SELECT
        *

    FROM {{ ref('dim_station') }}

    WHERE identity_source = 'gbfs_observed'

)

SELECT
    SHA2(
        TO_JSON(
            NAMED_STRUCT(
                'capture_id', s.capture_id,
                'station_id', s.station_id
            )
        ),
        256
    ) AS station_snapshot_key,

    COALESCE(
        d.station_key,
        'UNKNOWN_NO_VERSION'
    ) AS station_key,

    s.station_id,

    s.capture_id,

    s.captured_at_utc,

    s.source_last_updated_at,

    s.station_last_reported_at,

    s.station_report_age_seconds,

    s.feed_age_seconds,

    s.freshness_category,

    s.operational_classification,

    s.is_installed,

    s.is_renting,

    s.is_returning,

    s.num_bikes_available,

    s.num_ebikes_available,

    s.num_bikes_disabled,

    s.num_docks_available,

    s.num_docks_disabled,

    s.num_scooters_available,

    s.num_scooters_unavailable,

    s.is_renting_without_bikes,

    s.is_renting_without_ebikes,

    s.is_returning_without_docks,

    s.is_ebike_inventory_warning,

    d.station_type,

    d.capacity,

    d.station_key IS NOT NULL
        AS has_observed_station_version,

    s.source_file_path,

    s.ingestion_run_id,

    1 AS station_observation_count

FROM status s

LEFT JOIN station_versions d

    ON s.station_id = d.gbfs_station_id

    AND s.captured_at_utc >= d.valid_from

    AND (

        s.captured_at_utc < d.valid_to

        OR d.valid_to IS NULL

    )

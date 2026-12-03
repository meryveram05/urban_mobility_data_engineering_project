WITH trips AS (

    SELECT
        *

    FROM {{ ref('trips') }}

    WHERE is_valid

),

station_keys AS (

    SELECT
        station_key,
        divvy_station_id

    FROM {{ ref('dim_station') }}

    WHERE identity_source =
        'divvy_unresolved_history'

),

mapping AS (

    SELECT
        *

    FROM {{ ref('vw_station_identity_mapping') }}

)

SELECT
    t.ride_id,

    d.date_key,

    t.trip_date,

    t.trip_hour,

    t.started_at_local,

    t.ended_at_local,

    t.started_at_utc,

    t.ended_at_utc,

    t.rideable_type,

    t.member_casual,

    t.start_station_id,

    t.end_station_id,

    t.start_station_name,

    t.end_station_name,

    COALESCE(
        origin.station_key,

        CASE
            WHEN t.start_station_id IS NULL
              OR TRIM(t.start_station_id) = ''
                THEN 'UNKNOWN_MISSING_ID'

            ELSE 'UNKNOWN_NO_VERSION'
        END

    ) AS start_station_key,

    COALESCE(
        destination.station_key,

        CASE
            WHEN t.end_station_id IS NULL
              OR TRIM(t.end_station_id) = ''
                THEN 'UNKNOWN_MISSING_ID'

            ELSE 'UNKNOWN_NO_VERSION'
        END

    ) AS end_station_key,

    t.start_lat,

    t.start_lng,

    t.end_lat,

    t.end_lng,

    t.duration_seconds,

    t.wall_clock_duration_seconds,

    CASE
        WHEN t.start_station_id IS NULL
          OR TRIM(t.start_station_id) = ''
            THEN 'missing_id'

        ELSE COALESCE(
            origin_map.mapping_status,
            'unmatched'
        )
    END AS start_mapping_status,

    CASE
        WHEN t.end_station_id IS NULL
          OR TRIM(t.end_station_id) = ''
            THEN 'missing_id'

        ELSE COALESCE(
            destination_map.mapping_status,
            'unmatched'
        )
    END AS end_mapping_status,

    origin_map.gbfs_station_id
        AS candidate_start_gbfs_station_id,

    destination_map.gbfs_station_id
        AS candidate_end_gbfs_station_id,

    origin_map.reference_observed_at_utc
        AS start_mapping_observed_at_utc,

    destination_map.reference_observed_at_utc
        AS end_mapping_observed_at_utc,

    t.source_period,

    t.batch_id,

    t.source_file,

    1 AS trip_count

FROM trips t

LEFT JOIN {{ ref('dim_date') }} d

    ON t.trip_date = d.calendar_date

LEFT JOIN station_keys origin

    ON t.start_station_id = origin.divvy_station_id

LEFT JOIN station_keys destination

    ON t.end_station_id = destination.divvy_station_id

LEFT JOIN mapping origin_map

    ON t.start_station_id = origin_map.divvy_station_id

LEFT JOIN mapping destination_map

    ON t.end_station_id = destination_map.divvy_station_id

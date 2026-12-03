WITH typed AS (

    SELECT
        ride_id,
        rideable_type,

        TRY_CAST(started_at AS TIMESTAMP_NTZ)
            AS started_at_local,

        TRY_CAST(ended_at AS TIMESTAMP_NTZ)
            AS ended_at_local,

        start_station_name,
        start_station_id,
        end_station_name,
        end_station_id,

        TRY_CAST(start_lat AS DOUBLE) AS start_lat,
        TRY_CAST(start_lng AS DOUBLE) AS start_lng,
        TRY_CAST(end_lat AS DOUBLE) AS end_lat,
        TRY_CAST(end_lng AS DOUBLE) AS end_lng,

        start_lat AS raw_start_lat,
        start_lng AS raw_start_lng,
        end_lat AS raw_end_lat,
        end_lng AS raw_end_lng,

        started_at AS raw_started_at,
        ended_at AS raw_ended_at,

        member_casual,

        source_file,
        source_period,
        ingested_at,
        batch_id

    FROM {{ source('bronze', 'raw_divvy_trips') }}

),

validated AS (

    SELECT
        *,

        FILTER(
            ARRAY(

                CASE
                    WHEN ride_id IS NULL
                      OR TRIM(ride_id) = ''
                    THEN 'MISSING_RIDE_ID'
                END,

                CASE
                    WHEN started_at_local IS NULL
                      OR ended_at_local IS NULL
                    THEN 'INVALID_TIMESTAMP'
                END,

                CASE
                    WHEN rideable_type IS NULL
                      OR member_casual IS NULL
                    THEN 'MISSING_CATEGORY'
                END,

                CASE
                    WHEN start_lat IS NULL
                      OR start_lng IS NULL
                    THEN 'MISSING_START_COORDINATES'
                END,

                CASE
                    WHEN
                        (raw_end_lat IS NOT NULL
                         AND end_lat IS NULL)
                        OR
                        (raw_end_lng IS NOT NULL
                         AND end_lng IS NULL)
                    THEN 'INVALID_COORDINATE_TYPE'
                END,

                CASE
                    WHEN start_lat NOT BETWEEN -90 AND 90
                      OR start_lng NOT BETWEEN -180 AND 180
                      OR end_lat NOT BETWEEN -90 AND 90
                      OR end_lng NOT BETWEEN -180 AND 180
                    THEN 'INVALID_COORDINATE_RANGE'
                END

            ),
            error -> error IS NOT NULL

        ) AS dq_errors

    FROM typed

)

SELECT
    *,

    SIZE(dq_errors) = 0 AS is_valid,

    CAST(started_at_local AS DATE) AS trip_date,

    HOUR(started_at_local) AS trip_hour,

    TIMESTAMPDIFF(
        SECOND,
        started_at_local,
        ended_at_local
    ) AS wall_clock_duration_seconds,

    CAST(NULL AS TIMESTAMP) AS started_at_utc,

    CAST(NULL AS TIMESTAMP) AS ended_at_utc,

    CAST(NULL AS DECIMAL(18,6)) AS duration_seconds,

    COALESCE(
        rideable_type NOT IN (
            'classic_bike',
            'electric_bike'
        ),
        FALSE
    ) AS is_unknown_rideable_type,

    COALESCE(
        member_casual NOT IN ('member', 'casual'),
        FALSE
    ) AS is_unknown_member_type,

    DATE_FORMAT(started_at_local, 'yyyyMM')
        <> source_period AS is_period_mismatch

FROM validated

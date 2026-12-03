WITH validated AS (

    SELECT
        *,

        COALESCE(
            lat BETWEEN -90 AND 90
            AND lon BETWEEN -180 AND 180,
            FALSE
        ) AS is_coordinate_valid,

        COALESCE(
            capacity >= 0,
            FALSE
        ) AS is_capacity_valid,

        FILTER(
            ARRAY(

                CASE
                    WHEN station_id IS NULL
                      OR TRIM(station_id) = ''
                    THEN 'MISSING_STATION_ID'
                END,

                CASE
                    WHEN name IS NULL
                      OR TRIM(name) = ''
                    THEN 'MISSING_STATION_NAME'
                END,

                CASE
                    WHEN lat IS NULL
                      OR lon IS NULL
                      OR lat NOT BETWEEN -90 AND 90
                      OR lon NOT BETWEEN -180 AND 180
                    THEN 'INVALID_COORDINATES'
                END,

                CASE
                    WHEN capacity IS NULL
                      OR capacity < 0
                    THEN 'INVALID_CAPACITY'
                END

            ),
            error -> error IS NOT NULL

        ) AS dq_errors

    FROM {{
        source(
            'bronze',
            'raw_gbfs_station_information'
        )
    }}

)

SELECT
    *,

    SIZE(dq_errors) = 0 AS is_valid,

    CASE
        WHEN is_coordinate_valid THEN
            lat BETWEEN 41 AND 43
            AND lon BETWEEN -89 AND -87
    END AS is_within_local_range,

    TIMESTAMPDIFF(
        SECOND,
        source_last_updated_at,
        captured_at_utc
    ) AS feed_age_seconds,

    COALESCE(
        station_type NOT IN (
            'classic',
            'lightweight'
        ),
        FALSE
    ) AS is_unknown_station_type

FROM validated

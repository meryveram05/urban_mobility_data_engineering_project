WITH validated AS (

    SELECT
        *,

        FILTER(
            ARRAY(

                CASE
                    WHEN station_id IS NULL
                      OR TRIM(station_id) = ''
                    THEN 'MISSING_STATION_ID'
                END,

                CASE
                    WHEN is_installed IS NULL
                      OR is_renting IS NULL
                      OR is_returning IS NULL
                      OR is_installed NOT IN (0,1)
                      OR is_renting NOT IN (0,1)
                      OR is_returning NOT IN (0,1)
                    THEN 'INVALID_OPERATIONAL_INDICATOR'
                END,

                CASE
                    WHEN num_bikes_available IS NULL
                      OR num_bikes_disabled IS NULL
                      OR num_docks_available IS NULL
                      OR num_docks_disabled IS NULL
                      OR num_ebikes_available IS NULL
                    THEN 'MISSING_INVENTORY'
                END,

                CASE
                    WHEN num_bikes_available < 0
                      OR num_bikes_disabled < 0
                      OR num_docks_available < 0
                      OR num_docks_disabled < 0
                      OR num_ebikes_available < 0
                      OR num_scooters_available < 0
                      OR num_scooters_unavailable < 0
                    THEN 'NEGATIVE_INVENTORY'
                END

            ),
            error -> error IS NOT NULL

        ) AS dq_errors

    FROM {{
        source(
            'bronze',
            'raw_gbfs_station_status'
        )
    }}

),

typed AS (

    SELECT
        * EXCEPT (
            is_installed,
            is_renting,
            is_returning
        ),

        CASE
            WHEN is_installed IN (0,1)
            THEN CAST(is_installed AS BOOLEAN)
        END AS is_installed,

        CASE
            WHEN is_renting IN (0,1)
            THEN CAST(is_renting AS BOOLEAN)
        END AS is_renting,

        CASE
            WHEN is_returning IN (0,1)
            THEN CAST(is_returning AS BOOLEAN)
        END AS is_returning,

        CASE
            WHEN last_reported BETWEEN 1 AND 253402300799
            THEN TIMESTAMP_SECONDS(last_reported)
        END AS station_last_reported_at

    FROM validated

),

enriched AS (

    SELECT
        *,

        SIZE(dq_errors) = 0 AS is_valid,

        TIMESTAMPDIFF(
            SECOND,
            station_last_reported_at,
            captured_at_utc
        ) AS station_report_age_seconds,

        TIMESTAMPDIFF(
            SECOND,
            source_last_updated_at,
            captured_at_utc
        ) AS feed_age_seconds,

        CASE
            WHEN is_installed IS NULL
              OR is_renting IS NULL
              OR is_returning IS NULL
                THEN 'unknown'

            WHEN NOT is_installed
                 AND (is_renting OR is_returning)
                THEN 'potential_inconsistency'

            WHEN NOT is_installed
                THEN 'not_installed'

            WHEN is_renting AND is_returning
                THEN 'fully_operational'

            WHEN is_renting
                THEN 'renting_only'

            WHEN is_returning
                THEN 'returning_only'

            ELSE 'installed_without_service'

        END AS operational_classification

    FROM typed

)

SELECT
    *,

    CASE
        WHEN last_reported IS NULL
            THEN 'missing'
        WHEN station_last_reported_at IS NULL
            THEN 'invalid_timestamp'
        WHEN station_report_age_seconds < 0
            THEN 'future_report'
        WHEN station_report_age_seconds <= 60
            THEN 'up_to_1_minute'
        WHEN station_report_age_seconds <= 300
            THEN '1_to_5_minutes'
        WHEN station_report_age_seconds <= 3600
            THEN '5_to_60_minutes'
        WHEN station_report_age_seconds <= 86400
            THEN '1_to_24_hours'
        ELSE 'over_24_hours'
    END AS freshness_category,

    (
        is_installed
        AND is_renting
        AND num_bikes_available = 0
    ) AS is_renting_without_bikes,

    (
        is_installed
        AND is_renting
        AND num_ebikes_available = 0
    ) AS is_renting_without_ebikes,

    (
        is_installed
        AND is_returning
        AND num_docks_available = 0
    ) AS is_returning_without_docks,

    num_ebikes_available > num_bikes_available
        AS is_ebike_inventory_warning

FROM enriched

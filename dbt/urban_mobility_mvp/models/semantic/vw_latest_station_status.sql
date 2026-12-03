{{ config(materialized='view') }}

WITH latest_capture AS (

    SELECT
        capture_id

    FROM {{ ref('fct_station_snapshot') }}

    GROUP BY
        capture_id,
        captured_at_utc

    ORDER BY
        captured_at_utc DESC,
        capture_id DESC

    LIMIT 1

)

SELECT
    f.station_id,

    f.station_key,

    f.capture_id,

    f.captured_at_utc,

    d.station_name,

    d.station_type,

    d.latitude,

    d.longitude,

    d.capacity,

    f.operational_classification,

    f.num_bikes_available,

    f.num_ebikes_available,

    f.num_docks_available,

    f.num_bikes_disabled,

    f.is_renting_without_bikes,

    f.is_returning_without_docks,

    f.station_report_age_seconds,

    f.freshness_category,

    f.has_observed_station_version

FROM {{ ref('fct_station_snapshot') }} f

JOIN latest_capture c

    ON f.capture_id = c.capture_id

LEFT JOIN {{ ref('dim_station') }} d

    ON f.station_key = d.station_key

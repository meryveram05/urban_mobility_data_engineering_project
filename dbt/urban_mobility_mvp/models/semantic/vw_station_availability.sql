{{ config(materialized='view') }}

SELECT
    capture_id,

    captured_at_utc,

    COUNT(*) AS stations_observed,

    COUNT_IF(is_installed)
        AS installed_stations,

    COUNT_IF(
        operational_classification =
        'fully_operational'
    ) AS fully_operational_stations,

    SUM(num_bikes_available)
        AS reported_bikes_available,

    SUM(num_ebikes_available)
        AS reported_ebikes_available,

    SUM(num_docks_available)
        AS reported_docks_available,

    SUM(num_bikes_disabled)
        AS reported_bikes_disabled,

    COUNT_IF(is_renting_without_bikes)
        AS stations_without_bikes,

    COUNT_IF(is_returning_without_docks)
        AS stations_without_docks,

    COUNT_IF(
        freshness_category = 'over_24_hours'
    ) AS stations_report_over_24h,

    COUNT_IF(has_observed_station_version)
        AS stations_with_information,

    ROUND(
        100.0
        * COUNT_IF(is_renting_without_bikes)
        / NULLIF(
            COUNT_IF(is_installed AND is_renting),
            0
        ),
        2
    ) AS renting_stations_without_bikes_pct,

    ROUND(
        100.0
        * COUNT_IF(
            freshness_category = 'over_24_hours'
        )
        / NULLIF(COUNT(*), 0),
        2
    ) AS old_reports_pct

FROM {{ ref('fct_station_snapshot') }}

GROUP BY
    capture_id,
    captured_at_utc

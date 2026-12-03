{{ config(materialized='view') }}

WITH quality AS (

    SELECT
        'Divvy Trips' AS dataset,

        COUNT(*) AS total_records,

        COUNT_IF(is_valid) AS valid_records,

        COUNT_IF(NOT is_valid)
            AS quarantined_records

    FROM {{ ref('trips') }}

    UNION ALL

    SELECT
        'GBFS Station Information',

        COUNT(*),

        COUNT_IF(is_valid),

        COUNT_IF(NOT is_valid)

    FROM {{ ref('station_information') }}

    UNION ALL

    SELECT
        'GBFS Station Status',

        COUNT(*),

        COUNT_IF(is_valid),

        COUNT_IF(NOT is_valid)

    FROM {{ ref('station_status') }}

)

SELECT
    *,

    ROUND(
        100.0 * valid_records
        / NULLIF(total_records, 0),
        4
    ) AS valid_records_pct,

    ROUND(
        100.0 * quarantined_records
        / NULLIF(total_records, 0),
        4
    ) AS quarantine_pct

FROM quality

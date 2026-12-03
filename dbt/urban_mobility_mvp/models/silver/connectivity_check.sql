SELECT
    'divvy_trips' AS dataset,
    COUNT(*) AS record_count
FROM {{ source('bronze', 'raw_divvy_trips') }}

UNION ALL

SELECT
    'station_information' AS dataset,
    COUNT(*) AS record_count
FROM {{ source('bronze', 'raw_gbfs_station_information') }}

UNION ALL

SELECT
    'station_status' AS dataset,
    COUNT(*) AS record_count
FROM {{ source('bronze', 'raw_gbfs_station_status') }}

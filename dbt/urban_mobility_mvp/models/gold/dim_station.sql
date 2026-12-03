WITH observations AS (

    SELECT
        CONCAT('gbfs:', station_id)
            AS station_identity_key,

        station_id AS gbfs_station_id,

        short_name,

        name AS station_name,

        station_type,

        lat AS latitude,

        lon AS longitude,

        capacity,

        captured_at_utc,

        capture_id,

        SHA2(
            TO_JSON(
                NAMED_STRUCT(
                    'name', name,
                    'short_name', short_name,
                    'station_type', station_type,
                    'latitude', lat,
                    'longitude', lon,
                    'capacity', capacity
                ),
                MAP('ignoreNullFields', 'false')
            ),
            256
        ) AS attribute_hash

    FROM {{ ref('station_information') }}

    WHERE is_valid

),

ranked AS (

    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY
                station_identity_key,
                captured_at_utc
            ORDER BY capture_id
        ) AS observation_rank

    FROM observations

),

ordered AS (

    SELECT
        *,

        LAG(attribute_hash) OVER (
            PARTITION BY station_identity_key
            ORDER BY captured_at_utc
        ) AS previous_hash

    FROM ranked

    WHERE observation_rank = 1

),

changes AS (

    SELECT
        *

    FROM ordered

    WHERE previous_hash IS NULL
       OR previous_hash <> attribute_hash

),

versions AS (

    SELECT
        *,

        captured_at_utc AS valid_from,

        LEAD(captured_at_utc) OVER (
            PARTITION BY station_identity_key
            ORDER BY captured_at_utc
        ) AS valid_to

    FROM changes

),

gbfs_dimension AS (

    SELECT
        SHA2(
            CONCAT(
                station_identity_key,
                '|',
                CAST(UNIX_MICROS(valid_from) AS STRING)
            ),
            256
        ) AS station_key,

        station_identity_key,

        CAST(NULL AS STRING) AS divvy_station_id,

        gbfs_station_id,

        short_name,

        station_name,

        station_type,

        latitude,

        longitude,

        capacity,

        valid_from,

        valid_to,

        valid_to IS NULL AS is_current,

        attribute_hash,

        'gbfs_observed' AS identity_source

    FROM versions

),

divvy_endpoints AS (

    SELECT
        start_station_id AS divvy_station_id

    FROM {{ ref('trips') }}

    WHERE is_valid
      AND start_station_id IS NOT NULL
      AND TRIM(start_station_id) <> ''

    UNION

    SELECT
        end_station_id AS divvy_station_id

    FROM {{ ref('trips') }}

    WHERE is_valid
      AND end_station_id IS NOT NULL
      AND TRIM(end_station_id) <> ''

),

divvy_dimension AS (

    SELECT
        SHA2(
            CONCAT('divvy:', divvy_station_id),
            256
        ) AS station_key,

        CONCAT('divvy:', divvy_station_id)
            AS station_identity_key,

        divvy_station_id,

        CAST(NULL AS STRING) AS gbfs_station_id,

        CAST(NULL AS STRING) AS short_name,

        CAST(NULL AS STRING) AS station_name,

        CAST(NULL AS STRING) AS station_type,

        CAST(NULL AS DOUBLE) AS latitude,

        CAST(NULL AS DOUBLE) AS longitude,

        CAST(NULL AS BIGINT) AS capacity,

        CAST(NULL AS TIMESTAMP) AS valid_from,

        CAST(NULL AS TIMESTAMP) AS valid_to,

        TRUE AS is_current,

        CAST(NULL AS STRING) AS attribute_hash,

        'divvy_unresolved_history' AS identity_source

    FROM divvy_endpoints

),

special_members AS (

    SELECT
        special_key AS station_key,

        special_key AS station_identity_key,

        CAST(NULL AS STRING) AS divvy_station_id,

        CAST(NULL AS STRING) AS gbfs_station_id,

        CAST(NULL AS STRING) AS short_name,

        special_name AS station_name,

        CAST(NULL AS STRING) AS station_type,

        CAST(NULL AS DOUBLE) AS latitude,

        CAST(NULL AS DOUBLE) AS longitude,

        CAST(NULL AS BIGINT) AS capacity,

        CAST(NULL AS TIMESTAMP) AS valid_from,

        CAST(NULL AS TIMESTAMP) AS valid_to,

        TRUE AS is_current,

        CAST(NULL AS STRING) AS attribute_hash,

        'special_member' AS identity_source

    FROM VALUES

        ('UNKNOWN_MISSING_ID', 'Missing station ID'),

        ('UNKNOWN_NO_VERSION', 'No observed station version')

    AS members(special_key, special_name)

)

SELECT * FROM gbfs_dimension

UNION ALL

SELECT * FROM divvy_dimension

UNION ALL

SELECT * FROM special_members

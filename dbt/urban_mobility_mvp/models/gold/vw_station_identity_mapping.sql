{{ config(materialized='view') }}

WITH latest_information AS (

    SELECT
        *

    FROM {{ ref('station_information') }}

    WHERE is_valid

      AND captured_at_utc = (

          SELECT MAX(captured_at_utc)

          FROM {{ ref('station_information') }}

          WHERE is_valid

      )

),

candidates AS (

    SELECT
        short_name AS divvy_station_id,

        COUNT(DISTINCT station_id)
            AS candidate_count,

        MIN(station_id)
            AS candidate_gbfs_station_id,

        MAX(captured_at_utc)
            AS reference_observed_at_utc

    FROM latest_information

    WHERE short_name IS NOT NULL
      AND TRIM(short_name) <> ''

    GROUP BY short_name

)

SELECT
    divvy_station_id,

    CASE
        WHEN candidate_count = 1
        THEN candidate_gbfs_station_id
    END AS gbfs_station_id,

    candidate_count,

    reference_observed_at_utc,

    'short_name' AS matched_on,

    CASE
        WHEN candidate_count = 1
            THEN 'candidate_match'
        ELSE 'ambiguous_match'
    END AS mapping_status

FROM candidates

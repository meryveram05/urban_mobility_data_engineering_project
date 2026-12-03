{{ config(materialized='view') }}

WITH endpoints AS (

    SELECT
        source_period,

        'origin' AS endpoint_role,

        start_mapping_status AS mapping_status

    FROM {{ ref('fct_trips') }}

    UNION ALL

    SELECT
        source_period,

        'destination' AS endpoint_role,

        end_mapping_status AS mapping_status

    FROM {{ ref('fct_trips') }}

),

aggregated AS (

    SELECT
        source_period,

        endpoint_role,

        mapping_status,

        COUNT(*) AS endpoint_count

    FROM endpoints

    GROUP BY
        source_period,
        endpoint_role,
        mapping_status

)

SELECT
    *,

    ROUND(
        100.0 * endpoint_count
        / NULLIF(
            SUM(endpoint_count) OVER (
                PARTITION BY
                    source_period,
                    endpoint_role
            ),
            0
        ),
        2
    ) AS endpoint_pct

FROM aggregated

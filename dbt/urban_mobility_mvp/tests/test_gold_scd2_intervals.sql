WITH versions AS (

    SELECT
        *,

        LEAD(valid_from) OVER (

            PARTITION BY station_identity_key

            ORDER BY valid_from

        ) AS next_valid_from

    FROM {{ ref('dim_station') }}

    WHERE identity_source = 'gbfs_observed'

)

SELECT *

FROM versions

WHERE

    valid_from IS NULL

    OR (

        valid_to IS NOT NULL

        AND valid_to <= valid_from

    )

    OR NOT (valid_to <=> next_valid_from)

    OR is_current <> (valid_to IS NULL)

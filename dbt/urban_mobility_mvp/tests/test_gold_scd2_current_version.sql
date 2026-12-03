SELECT
    station_identity_key

FROM {{ ref('dim_station') }}

GROUP BY station_identity_key

HAVING COUNT_IF(is_current) <> 1

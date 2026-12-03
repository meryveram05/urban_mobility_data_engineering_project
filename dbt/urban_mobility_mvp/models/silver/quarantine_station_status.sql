{{ config(materialized='view') }}

SELECT *
FROM {{ ref('station_status') }}
WHERE NOT is_valid

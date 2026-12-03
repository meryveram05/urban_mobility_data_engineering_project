{{ config(materialized='view') }}

SELECT *
FROM {{ ref('station_information') }}
WHERE NOT is_valid

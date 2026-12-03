{{ config(materialized='view') }}

SELECT *
FROM {{ ref('trips') }}
WHERE NOT is_valid

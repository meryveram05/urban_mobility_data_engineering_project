
{{ config(materialized='table') }}

SELECT
    1 AS test_id,
    'Urban Mobility' AS project_name,
    CURRENT_TIMESTAMP() AS executed_at


WITH expected AS (

    SELECT COUNT(*) AS record_count

    FROM {{ ref('trips') }}

    WHERE is_valid

),

actual AS (

    SELECT COUNT(*) AS record_count

    FROM {{ ref('fct_trips') }}

)

SELECT
    expected.record_count AS expected_count,

    actual.record_count AS actual_count

FROM expected

CROSS JOIN actual

WHERE expected.record_count <> actual.record_count

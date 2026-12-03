{{ config(materialized='view') }}

SELECT
    t.trip_date,

    d.year_month,

    d.month_name,

    d.day_name,

    d.is_weekend,

    t.member_casual,

    t.rideable_type,

    SUM(t.trip_count) AS total_trips

FROM {{ ref('fct_trips') }} t

JOIN {{ ref('dim_date') }} d

    ON t.date_key = d.date_key

GROUP BY
    t.trip_date,
    d.year_month,
    d.month_name,
    d.day_name,
    d.is_weekend,
    t.member_casual,
    t.rideable_type

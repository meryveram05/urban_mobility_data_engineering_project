WITH date_bounds AS (

    SELECT
        MIN(trip_date) AS min_date,
        MAX(trip_date) AS max_date

    FROM {{ ref('trips') }}

    WHERE is_valid

),

calendar AS (

    SELECT
        EXPLODE(
            SEQUENCE(
                min_date,
                max_date,
                INTERVAL 1 DAY
            )
        ) AS calendar_date

    FROM date_bounds

)

SELECT
    CAST(
        DATE_FORMAT(calendar_date, 'yyyyMMdd')
        AS INT
    ) AS date_key,

    calendar_date,

    YEAR(calendar_date) AS year,

    QUARTER(calendar_date) AS quarter,

    MONTH(calendar_date) AS month_number,

    DATE_FORMAT(calendar_date, 'MMMM')
        AS month_name,

    DATE_FORMAT(calendar_date, 'yyyy-MM')
        AS year_month,

    DAY(calendar_date) AS day_of_month,

    DAYOFWEEK(calendar_date) AS day_of_week,

    DATE_FORMAT(calendar_date, 'EEEE')
        AS day_name,

    WEEKOFYEAR(calendar_date) AS week_number,

    DAYOFWEEK(calendar_date) IN (1,7)
        AS is_weekend

FROM calendar

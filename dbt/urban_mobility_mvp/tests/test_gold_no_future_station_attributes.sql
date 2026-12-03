SELECT
    f.station_snapshot_key,

    f.captured_at_utc,

    d.valid_from,

    d.valid_to

FROM {{ ref('fct_station_snapshot') }} f

JOIN {{ ref('dim_station') }} d

    ON f.station_key = d.station_key

WHERE d.identity_source = 'gbfs_observed'

  AND (

      f.captured_at_utc < d.valid_from

      OR (

          d.valid_to IS NOT NULL

          AND f.captured_at_utc >= d.valid_to

      )

  )

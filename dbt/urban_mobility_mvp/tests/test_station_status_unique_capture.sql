SELECT
    capture_id,
    station_id,
    COUNT(*) AS duplicate_count
FROM {{ ref('station_status') }}
WHERE station_id IS NOT NULL
  AND TRIM(station_id) <> ''
GROUP BY capture_id, station_id
HAVING COUNT(*) > 1

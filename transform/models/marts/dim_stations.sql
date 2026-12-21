-- One row per station, latest name and position.
-- Built from BOTH start and end stations, so every station
-- that appears in the fact table also exists here.

with stations as (

    select
        start_station_id  as station_id,
        start_station_name as station_name,
        start_station_lat  as latitude,
        start_station_lon  as longitude,
        started_at_utc     as seen_at
    from {{ ref('stg_trips') }}

    union all

    select
        end_station_id,
        end_station_name,
        end_station_lat,
        end_station_lon,
        ended_at_utc
    from {{ ref('stg_trips') }}

)

select station_id, station_name, latitude, longitude
from stations
where true
qualify row_number() over (partition by station_id order by seen_at desc) = 1
-- One row per real trip. Types cast, time zone converted, junk removed.

with source as (

    select
        *,
        _TABLE_SUFFIX as source_month   -- e.g. '2026_06', tells us which table the row came from
    from {{ source('raw', 'trips') }}

),

typed as (

    select
        timestamp(started_at)                                  as started_at_utc,
        timestamp(ended_at)                                    as ended_at_utc,
        datetime(timestamp(started_at), 'Europe/Oslo')         as started_at_local,
        datetime(timestamp(ended_at),   'Europe/Oslo')         as ended_at_local,
        cast(duration as int64)                                as duration_s,

        cast(start_station_id as int64)                        as start_station_id,
        start_station_name,
        cast(start_station_latitude  as float64)               as start_station_lat,
        cast(start_station_longitude as float64)               as start_station_lon,

        cast(end_station_id as int64)                          as end_station_id,
        end_station_name,
        cast(end_station_latitude  as float64)                 as end_station_lat,
        cast(end_station_longitude as float64)                 as end_station_lon,

        source_month
    from source

)

select *
from typed
where
    -- same rules as the notebook (cells 5 and 8)
    not (duration_s < 60 and start_station_id = end_station_id)   -- re-docks, not real demand
    and duration_s <= 3 * 60 * 60                                 -- lost / stuck bikes
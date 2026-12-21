with events as (

    -- every trip creates two events: -1 at the start station, +1 at the end station
    select start_station_id as station_id, started_at_local as event_at, -1 as delta
    from {{ ref('stg_trips') }}

    union all

    select end_station_id as station_id, ended_at_local as event_at, +1 as delta
    from {{ ref('stg_trips') }}

)

select
    station_id,
    date(event_at)              as event_date,
    extract(hour from event_at) as event_hour,
    countif(delta = -1)         as departures,
    countif(delta = +1)         as arrivals,
    sum(delta)                  as net_flow
from events
group by station_id, event_date, event_hour
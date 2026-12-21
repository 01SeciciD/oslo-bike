-- One row per station, month, day type and hour (0-23).
-- Average net flow per day. Hours with no trips are filled with 0.

with flow as (

    select
        station_id,
        event_date,
        date_trunc(event_date, month) as month,
        if(extract(dayofweek from event_date) between 2 and 6, 'Weekday', 'Weekend') as day_type,
        event_hour as hour,
        departures,
        arrivals,
        net_flow
    from {{ ref('fct_station_hourly_flow') }}

),

days as (

    select month, day_type, count(distinct event_date) as n_days
    from flow
    group by month, day_type

),

sums as (

    select
        station_id, month, day_type, hour,
        sum(departures) as departures,
        sum(arrivals)   as arrivals,
        sum(net_flow)   as net_flow
    from flow
    group by station_id, month, day_type, hour

),

-- every station/month/day-type gets all 24 hours, so "no trips" shows as 0, not as a gap
grid as (

    select station_id, month, day_type, hour
    from (select distinct station_id, month, day_type from flow)
    cross join unnest(generate_array(0, 23)) as hour

)

select
    station_id,
    s.station_name,
    month,
    day_type,
    hour,
    round(coalesce(sums.departures, 0) / days.n_days, 2) as departures_per_day,
    round(coalesce(sums.arrivals,   0) / days.n_days, 2) as arrivals_per_day,
    round(coalesce(sums.net_flow,   0) / days.n_days, 2) as net_flow_per_day
from grid
join days
    using (month, day_type)
left join sums
    using (station_id, month, day_type, hour)
left join {{ ref('dim_stations') }} as s
    using (station_id)
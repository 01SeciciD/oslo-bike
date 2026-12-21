-- One row per station and month.
-- Weekday morning rush (07:00-09:59, Oslo time), expressed per weekday.
-- Feeds the map, the top-10 table and the seasonal chart.

with weekdays_per_month as (

    -- how many weekdays with any activity are in each month? (the denominator)
    select
        date_trunc(event_date, month) as month,
        count(distinct event_date)    as n_weekdays
    from {{ ref('fct_station_hourly_flow') }}
    where extract(dayofweek from event_date) between 2 and 6   -- Mon..Fri (1 = Sunday)
    group by month

),

morning as (

    select
        station_id,
        date_trunc(event_date, month) as month,
        sum(departures)               as departures,
        sum(arrivals)                 as arrivals,
        sum(net_flow)                 as net_flow
    from {{ ref('fct_station_hourly_flow') }}
    where extract(dayofweek from event_date) between 2 and 6
      and event_hour between 7 and 9
    group by station_id, month

)

select
    station_id,
    s.station_name,
    s.latitude,
    s.longitude,
    concat(cast(s.latitude as string), ',', cast(s.longitude as string)) as lat_lon,   -- Looker Studio map format
    month,
    d.n_weekdays,
    round(m.departures / d.n_weekdays, 2) as departures_per_weekday_morning,
    round(m.arrivals   / d.n_weekdays, 2) as arrivals_per_weekday_morning,
    round(m.net_flow   / d.n_weekdays, 2) as net_flow_per_weekday_morning
from morning as m
join weekdays_per_month as d
    using (month)
left join {{ ref('dim_stations') }} as s
    using (station_id)
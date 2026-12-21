with flow as (

    select
        f.*,
        date_trunc(event_date, month)      as month,
        extract(dayofweek from event_date) as day_of_week   -- 1 = Sunday ... 7 = Saturday (BigQuery convention)
    from {{ ref('fct_station_hourly_flow') }} as f

),

-- how many Mondays, Tuesdays, ... are in each month of the data?
-- we divide by this to get "per average day", exactly like notebook cell 10
days as (

    select
        date_trunc(event_date, month)      as month,
        extract(dayofweek from event_date) as day_of_week,
        count(distinct event_date)         as n_days
    from {{ ref('fct_station_hourly_flow') }}
    group by month, day_of_week

)

select
    flow.station_id,
    s.station_name,
    s.latitude,
    s.longitude,
    flow.month,
    flow.day_of_week,
    format_date('%A', date_add(date '2023-01-01', interval flow.day_of_week - 1 day)) as day_name,  -- 2023-01-01 was a Sunday
    flow.day_of_week between 2 and 6   as is_weekday,
    flow.event_hour                    as hour,
    days.n_days,
    sum(flow.departures) / days.n_days as departures_per_day,
    sum(flow.arrivals)   / days.n_days as arrivals_per_day,
    sum(flow.net_flow)   / days.n_days as net_flow_per_day
from flow
join days
    using (month, day_of_week)
left join {{ ref('dim_stations') }} as s
    using (station_id)
group by
    station_id, station_name, latitude, longitude,
    month, day_of_week, day_name, is_weekday, hour, n_days
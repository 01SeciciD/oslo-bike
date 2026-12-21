-- One row per station and season year.
-- Season = May-October, weekdays, 07:00-09:59 (Oslo time).
-- Labels each station as losing, balanced or gaining bikes. Feeds the map.

with weekdays_in_season as (

    select
        extract(year from event_date) as season_year,
        count(distinct event_date)    as n_weekdays
    from {{ ref('fct_station_hourly_flow') }}
    where extract(month from event_date) between 5 and 10
      and extract(dayofweek from event_date) between 2 and 6
    group by season_year

),

morning as (

    select
        station_id,
        extract(year from event_date) as season_year,
        sum(departures) as departures,
        sum(arrivals)   as arrivals,
        sum(net_flow)   as net_flow
    from {{ ref('fct_station_hourly_flow') }}
    where extract(month from event_date) between 5 and 10
      and extract(dayofweek from event_date) between 2 and 6
      and event_hour between 7 and 9
    group by station_id, season_year

),

per_weekday as (

    select
        m.station_id,
        m.season_year,
        m.departures / w.n_weekdays as departures_per_weekday_morning,
        m.net_flow   / w.n_weekdays as net_flow_per_weekday_morning
    from morning as m
    join weekdays_in_season as w
        using (season_year)

)

select
    station_id,
    s.station_name,
    concat(cast(s.latitude as string), ',', cast(s.longitude as string)) as lat_lon,
    season_year,
    round(departures_per_weekday_morning, 2) as departures_per_weekday_morning,
    round(net_flow_per_weekday_morning, 2)   as net_flow_per_weekday_morning,
    round(-1 * net_flow_per_weekday_morning, 2) as bikes_lost_per_weekday_morning,
    case
        when net_flow_per_weekday_morning <= -3 then 'Loses bikes'
        when net_flow_per_weekday_morning >=  3 then 'Gains bikes'
        else 'Balanced'
    end as station_role
from per_weekday
left join {{ ref('dim_stations') }} as s
    using (station_id)
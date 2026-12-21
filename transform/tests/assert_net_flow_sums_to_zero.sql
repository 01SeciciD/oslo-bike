-- Every trip is one departure (-1) and one arrival (+1),
-- so summed over all stations and hours, net flow must be exactly 0.
select sum(net_flow) as total_net_flow
from {{ ref('fct_station_hourly_flow') }}
having sum(net_flow) != 0

# Where do Oslo's city bikes run out?

** Live dashboard:** 
https://datastudio.google.com/s/qAyBMlz9-mw

---

It's 08:30 on a weekday morning in summer. You walk to the city bike station on Fagerheimgata, in Grünerløkka, to ride to work. The docks are empty.

That isn't bad luck. It happens almost every weekday morning, and it's predictable. Between 07:00 and 10:00, about 18 people take a bike from Fagerheimgata and only about 3 bring one back. A short ride away, in the city centre, Bankplassen has the opposite problem: bikes pile up until there's nowhere left to park.

This project measures that imbalance for every Oslo City Bike station, month by month, and turns it into a simple plan: **where the operator should bring bikes, how many, and when in the year.**

The whole thing runs by itself. On the 5th of every month, a scheduled job downloads the newest trip data, rebuilds the database, tests it, and the dashboard updates.

---

## What I found

**1. Residential stations empty out every weekday morning.**
Fagerheimgata loses about **16 bikes per weekday morning** (07:00–09:59, May–October 2026). In June it's closer to **17**. Most of the stations at the top of the list are in the same areas: Grünerløkka, Sagene, St. Hanshaugen and Sofienberg. People live there and ride *out* to work.

**2. Central stations fill up instead.**
Bankplassen *gains* about **38 bikes** per weekday morning, and other central stations near the harbour show the same pattern. Bikes flow from where people live to where they work, every single morning.

**3. The stations don't refill on their own.**
Over a full weekday, Fagerheimgata loses about 21 bikes and gets only about 6 back in the afternoon and evening. It ends each day roughly **15 bikes short**. A station can't keep losing 15 bikes a day, so something is already putting them back: the operator's service vans. The data shows how big a job that is.

**4. It's a seasonal problem, and July is the surprise.**
In winter (December–February) the morning drain is almost zero. It builds up through spring, peaks at **17–19 bikes** from May to September, and then, in the middle of summer, it **halves in July** (7.8 in 2025, 9.3 in 2026). That's *fellesferie*: much of Norway goes on holiday at the same time, and the commuters disappear. The weather is at its best and the bikes stay put, which tells us this demand is driven by **commuting**, not by leisure.

**5. The pattern repeats almost exactly from one year to the next.**
June 2025: 16.7. June 2026: 17.1. August: 18.6 vs 19.0. Demand that predictable can be planned weeks ahead instead of handled on the day.

## So what should the operator do?

- **Restock residential stations before 07:00 on weekdays.** Fagerheimgata needs about 16 bikes in place before the rush, and the other stations in the top 10 need between X and Y. *(fill in from your table)*
- **Clear central stations during the rush.** Bankplassen and the stations near it are the natural place to pick those bikes up again. One van route covers both jobs.
- **Plan van capacity by season, not by day.** Full capacity from May to October, about half in July, and very little from December to February.

## The dashboard

! + [Hourly profile for one station]+(docs/Deep-dive)
! + [Seasonal pattern]+(docs/Seasonal.png)
! + [overview ]+(docs/Overview.png)
---

## How it works

```
Oslo City Bike open data (monthly CSV files)
        │
        ▼
Python loader ──► BigQuery, raw layer (one table per month, loaded as-is)
        │
        ▼
dbt ──► cleaned trips ──► hourly flow per station ──► dashboard tables   (N automated tests)
        │
        ▼
Looker Studio dashboard

All of it runs on the 5th of every month via GitHub Actions.
```

**The key metric is net flow:** arrivals minus departures at a station. Negative means the station is losing bikes. I measure it for the weekday morning rush (07:00–09:59, Oslo time) and express it **per average weekday**, so months of different lengths can be compared fairly.

**Tools:** Python (pandas, requests) · Google BigQuery · dbt · Looker Studio · GitHub Actions

## The data, and what was wrong with it

The source is [Oslo City Bike's open trip data](https://oslobysykkel.no/en/apne-data/historisk): one row per trip, with start and end station, time and duration. Data: Oslo Bysykkel, used under LICENCE-NAME (see their open data page). This project covers **June 2025 to November 2026** (18 months, X trips, 277 stations). *(fill in the trip count)*

Real data is never clean. Things I had to deal with:
- **The timestamps are in UTC, not Oslo time.** Without converting them, the morning rush showed up at 06:00 instead of 08:00, and every recommendation would have been an hour or two off.
- **Trips under 60 seconds that end where they started** are people undocking and re-docking a bike (often a faulty one), not real demand. I removed them.
- **Trips over 3 hours** are mostly lost or stuck bikes. I removed those too.
- **Quiet hours have no rows at all.** An hour with zero trips simply doesn't exist in the data, so I built a complete 24-hour grid to make "nothing happened" show as zero instead of disappearing from the charts.

## How I know the numbers are right

- **Two independent implementations agree.** I first did the analysis in a pandas notebook, then rebuilt it in SQL with dbt. For June 2025 the notebook gave about −16 and the SQL pipeline −16.7.
- **Two separate dashboard tables agree.** The morning total from the hourly table (−15.5) matches the station table (−15.6) for the same period.
- **Bikes are conserved.** Every trip is one departure and one arrival, so net flow across all stations must sum to exactly zero. That's an automated test that runs every month, along with N-1 others.
- **The tests have already caught a real bug.** One station only ever appeared as an *end* station, so it was missing from the station list and showed up without a name. A not-null test failed, and I fixed it by building the station list from both start and end stations.

## Limitations

- **Trips show demand, not stock.** The data says how many bikes riders took and returned, not how many were actually standing at a station. The operator's van moves aren't in the data.
- **Empty stations hide demand.** When Fagerheimgata is empty at 08:30, the people who wanted a bike leave no trace. The real demand is probably *higher* than the numbers here.
- **Winter is partly supply.** Fewer bikes and stations are in service in winter, so the low winter numbers reflect both less demand and less supply.
- **Free-tier infrastructure.** The BigQuery sandbox deletes tables after 60 days, which is one reason the pipeline rebuilds everything every month.

## What I'd do next

- Add **weather data** (Frost API, Norwegian Meteorological Institute) to see how rain and temperature shift demand.
- Use the **real-time station feed** to measure how often stations are actually empty, and estimate the hidden demand.
- **Group neighbouring stations** (like the two Sofienbergparken stations) into the zones a van driver would actually visit.

---

## Repository structure

```
oslo-bike/
├── src/
│   ├── ingest.py              # downloads monthly trip files
│   └── load_bigquery.py       # loads them into BigQuery (raw layer)
├── notebooks/
│   └── 01_explore.ipynb       # first exploration and data quality checks
├── transform/                 # dbt project
│   ├── models/staging/        # cleaning: types, time zone, junk trips
│   ├── models/marts/          # flow per station, dashboard tables
│   └── tests/                 # custom test: net flow sums to zero
├── docs/                      # dashboard screenshots
└── .github/workflows/
    └── pipeline.yml           # monthly schedule


# 🦠 COVID-19 Data Exploration in SQL: South Africa vs the World

SQL analysis of the full pandemic (January 2020 – August 2024) using Our World in Data's COVID dataset. It compares South Africa with Africa, upper-middle-income countries and the world, and fixes several common errors in the well-known tutorial queries.

**Skills:** joins · CTEs · temp tables · window functions · aggregates · views · type casting · data-quality checks

## Key findings

**South Africa was hit harder than most of the world**

| | South Africa | Upper-middle-income countries | World | Africa |
|---|---|---|---|---|
| Reported deaths per million | **1,713** | 1,118 | 885 | 182 |
| Case fatality rate (deaths ÷ reported cases) | **2.5%** | 1.1% | 0.9% | 2.0% |
| Population fully vaccinated | **35%** | 79% | 65% | 32% |

- South Africa's death rate per million was **almost double the world's**, and **2nd highest of 50 African countries** with 1 million+ people (after Tunisia).
- Only **35% of South Africans were fully vaccinated**, about half the world level (65%).
- The high case fatality rate partly reflects testing: when only the sickest people are tested, reported cases undercount infections more than deaths.

![South Africa vs world](figures/south_africa_vs_world.png)

**Four waves, and Omicron was far less deadly**

- **Deadliest month: January 2021**, in the Beta wave, with 17,430 reported deaths.
- **Omicron's peak month (December 2021)** had about as many reported cases as Beta's (449,000 vs 454,000). Even Omicron's deadliest month (February 2022, 4,286) had **four times fewer deaths** than Beta's peak.

![South Africa waves](figures/south_africa_waves.png)

**Global picture**

- **776 million reported cases and 7.1 million reported deaths** worldwide, a 0.9% case fatality rate.
- **Peru** had the highest death rate of any country with 1 million+ people (6,490 per million). **South America** was the hardest-hit continent (3,104 per million).
- Africa's very low reported figures (0.9% of people infected, 182 deaths per million) point to limited testing and reporting more than to fewer infections.

## Data-quality issue found

The usual tutorial method adds up daily doses (`new_vaccinations`) with a rolling window. **For South Africa this captures only 48% of doses actually given** (20.0 million against 41.8 million reported), because daily figures are missing on many days. For the world it captures 99.9%. The analysis therefore uses the reported cumulative columns for vaccination rates (query 10).

## Errors fixed in the original queries

| Problem | Fix |
|---|---|
| "Rolling" vaccinations used `PARTITION BY location, date` with no `ORDER BY`, so they never rolled | `PARTITION BY location ORDER BY date` |
| `CONVERT(int, …)` overflows above 2.1 billion doses (India, China) | `BIGINT` |
| "Continent with highest death count" used `MAX(total_deaths)`, returning the worst *country* in each continent | Each country's latest total, then summed per continent |
| Division of integer or text columns can return 0 | Cast to `FLOAT` and use `NULLIF` to avoid dividing by zero |
| "Deaths per population" ranked raw death counts | Deaths per million added |

## Files

```
├── covid_analysis_sqlserver.sql   # SQL Server (T-SQL) version: joins, CTE, temp table, view
├── covid_analysis.sql             # the same analysis for DuckDB, labelled query by query
├── run_analysis.py                # runs covid_analysis.sql and saves results + charts
├── results/                       # output of every query as CSV (ready for Tableau or Power BI)
└── figures/                       # charts used in this README
```

## Run it

1. Download `owid-covid-data.csv` from [Our World in Data](https://github.com/owid/covid-19-data/tree/master/public/data) into a `data/` folder. At about 98 MB, it's too large to keep in this repo.
2. Run:

```bash
pip install -r requirements.txt
python run_analysis.py
```

**Data:** [Our World in Data COVID-19 dataset](https://ourworldindata.org/coronavirus) (CC BY 4.0). All figures are *reported* cases and deaths, which undercount the true toll, especially where testing was limited.

**Author:** Vernon Marubini · [Portfolio](https://vernonmarubini87.github.io) · [LinkedIn](https://www.linkedin.com/in/vernon-marubini-04321a20/)

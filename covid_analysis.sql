-- =====================================================================================
-- COVID-19 analysis: South Africa vs Africa vs the world (Jan 2020 – Aug 2024)
-- Data: Our World in Data. Runs on DuckDB via run_analysis.py, which loads two tables:
--   CovidDeaths       (cases, deaths, population)
--   CovidVaccinations (doses, people vaccinated)
-- Each query is labelled "-- name:" so the runner saves its result to results/<name>.csv.
-- A SQL Server (T-SQL) version of the same queries is in covid_analysis_sqlserver.sql.
-- Rows with a NULL continent are aggregates (World, Africa, income groups), not countries,
-- so country-level queries filter them out.
-- =====================================================================================


-- name: 01_country_summary
-- Latest totals per country: infection rate, deaths per million and case fatality rate (CFR).
-- CFR = deaths / reported cases. It depends heavily on how much a country tested.
WITH latest AS (
    SELECT location, continent, population,
           MAX(total_cases)  AS total_cases,
           MAX(total_deaths) AS total_deaths
    FROM CovidDeaths
    WHERE continent IS NOT NULL
    GROUP BY location, continent, population
)
SELECT location, continent, population, total_cases, total_deaths,
       ROUND(100.0 * total_cases  / population, 2)          AS pct_population_infected,
       ROUND(1e6   * total_deaths / population, 0)          AS deaths_per_million,
       ROUND(100.0 * total_deaths / NULLIF(total_cases, 0), 2) AS case_fatality_rate_pct
FROM latest
WHERE population >= 1000000          -- skip micro-states, whose per-capita figures swing wildly
ORDER BY deaths_per_million DESC;


-- name: 02_top10_deaths_per_million
-- Highest death toll relative to population (countries with 1m+ people).
SELECT location, continent,
       ROUND(1e6 * MAX(total_deaths) / population, 0) AS deaths_per_million
FROM CovidDeaths
WHERE continent IS NOT NULL AND population >= 1000000
GROUP BY location, continent, population
ORDER BY deaths_per_million DESC
LIMIT 10;


-- name: 03_continent_totals
-- FIX: the original query took MAX(total_deaths) per continent, which returns the single
-- worst country in each continent, not the continent's total. Sum each country's latest
-- total instead.
WITH country AS (
    SELECT continent, location, population, MAX(total_deaths) AS deaths, MAX(total_cases) AS cases
    FROM CovidDeaths
    WHERE continent IS NOT NULL
    GROUP BY continent, location, population
)
SELECT continent,
       SUM(cases)  AS total_cases,
       SUM(deaths) AS total_deaths,
       ROUND(1e6 * SUM(deaths) / SUM(population), 0)      AS deaths_per_million,
       ROUND(100.0 * SUM(deaths) / NULLIF(SUM(cases), 0), 2) AS case_fatality_rate_pct
FROM country
GROUP BY continent
ORDER BY deaths_per_million DESC;


-- name: 04_global_totals
-- FIX: cast to a decimal type before dividing so the death rate can't be rounded to 0
-- by integer division.
SELECT SUM(new_cases)  AS total_cases,
       SUM(new_deaths) AS total_deaths,
       ROUND(100.0 * SUM(new_deaths) / SUM(new_cases), 2) AS case_fatality_rate_pct
FROM CovidDeaths
WHERE continent IS NOT NULL;


-- name: 05_south_africa_vs_world
-- South Africa compared with Africa, upper-middle-income countries and the world.
-- Africa and the income group are OWID aggregates (continent IS NULL).
WITH d AS (
    SELECT location, population, MAX(total_cases) AS cases, MAX(total_deaths) AS deaths
    FROM CovidDeaths
    WHERE location IN ('South Africa', 'Africa', 'Upper-middle-income countries', 'World')
    GROUP BY location, population
),
v AS (
    SELECT location,
           MAX(people_vaccinated)       AS people_with_1_dose,
           MAX(people_fully_vaccinated) AS people_fully_vaccinated
    FROM CovidVaccinations
    WHERE location IN ('South Africa', 'Africa', 'Upper-middle-income countries', 'World')
    GROUP BY location
)
SELECT d.location,
       ROUND(100.0 * d.cases  / d.population, 1)               AS pct_population_infected,
       ROUND(1e6   * d.deaths / d.population, 0)               AS deaths_per_million,
       ROUND(100.0 * d.deaths / d.cases, 2)                    AS case_fatality_rate_pct,
       ROUND(100.0 * v.people_with_1_dose      / d.population, 1) AS pct_at_least_1_dose,
       ROUND(100.0 * v.people_fully_vaccinated / d.population, 1) AS pct_fully_vaccinated
FROM d JOIN v USING (location)
ORDER BY deaths_per_million DESC;


-- name: 06_south_africa_rank_in_africa
-- Where South Africa sits among African countries (1m+ people) on deaths per million.
WITH africa AS (
    SELECT location, ROUND(1e6 * MAX(total_deaths) / population, 0) AS deaths_per_million
    FROM CovidDeaths
    WHERE continent = 'Africa' AND population >= 1000000
    GROUP BY location, population
)
SELECT location, deaths_per_million,
       RANK() OVER (ORDER BY deaths_per_million DESC) AS rank_in_africa,
       COUNT(*) OVER ()                                AS countries_ranked
FROM africa
ORDER BY rank_in_africa
LIMIT 10;


-- name: 07_south_africa_monthly
-- South Africa month by month: the waves of reported cases and deaths.
SELECT DATE_TRUNC('month', date)       AS month,
       SUM(new_cases)                  AS new_cases,
       SUM(new_deaths)                 AS new_deaths
FROM CovidDeaths
WHERE location = 'South Africa'
GROUP BY 1
ORDER BY 1;


-- name: 08_south_africa_peak_months
-- The three deadliest months in South Africa.
SELECT DATE_TRUNC('month', date) AS month, SUM(new_deaths) AS deaths
FROM CovidDeaths
WHERE location = 'South Africa'
GROUP BY 1
ORDER BY deaths DESC
LIMIT 3;


-- name: 09_rolling_vaccinations
-- FIX 1: the original window was PARTITION BY location, date with no ORDER BY, so it
--        never rolled; each row only showed that day's doses. It now accumulates by date.
-- FIX 2: doses are summed as BIGINT; INT overflows past 2.1 billion (India, China).
-- NOTE 1: this counts doses, not people, so it can exceed 100% of the population.
--         For "% of people vaccinated", use people_vaccinated (query 05).
-- NOTE 2: summing daily doses only works when every day is reported. See query 10.
SELECT dea.location, dea.date, dea.population, vac.new_vaccinations,
       SUM(CAST(vac.new_vaccinations AS BIGINT))
           OVER (PARTITION BY dea.location ORDER BY dea.date) AS rolling_doses,
       ROUND(100.0 * SUM(CAST(vac.new_vaccinations AS BIGINT))
           OVER (PARTITION BY dea.location ORDER BY dea.date) / dea.population, 1) AS doses_per_100_people
FROM CovidDeaths dea
JOIN CovidVaccinations vac
  ON dea.location = vac.location AND dea.date = vac.date
WHERE dea.location IN ('South Africa', 'World')
ORDER BY dea.location, dea.date;


-- name: 10_vaccination_data_check
-- Data-quality check: does adding up daily doses match the reported cumulative total?
-- For South Africa it doesn't. Daily figures are missing on many days, so a rolling sum
-- of new_vaccinations (the usual tutorial method) badly undercounts doses.
SELECT location,
       MAX(total_vaccinations)                                         AS reported_total_doses,
       SUM(new_vaccinations)                                           AS sum_of_daily_doses,
       ROUND(100.0 * SUM(new_vaccinations) / MAX(total_vaccinations), 1) AS pct_captured_by_daily_sum,
       COUNT(new_vaccinations)                                         AS days_with_daily_figure,
       COUNT(total_vaccinations)                                       AS days_with_cumulative_figure
FROM CovidVaccinations
WHERE location IN ('South Africa', 'World')
GROUP BY location;

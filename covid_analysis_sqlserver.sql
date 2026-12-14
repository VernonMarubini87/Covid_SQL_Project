-- =====================================================================================
-- COVID-19 exploration in SQL Server (T-SQL)
-- Tables: PortfolioProject..CovidDeaths and PortfolioProject..CovidVaccinations,
-- imported from the Our World in Data COVID dataset.
--
-- Skills shown: joins, CTEs, temp tables, window functions, aggregates, views, type casting.
-- Fixes compared with the first version are marked "FIX".
-- The same analysis runs end to end in DuckDB (covid_analysis.sql + run_analysis.py),
-- which produces the results in results/.
-- =====================================================================================


-- 1. Starting data (country rows only: a NULL continent marks aggregates such as 'World')
SELECT location, date, total_cases, new_cases, total_deaths, population
FROM PortfolioProject..CovidDeaths
WHERE continent IS NOT NULL
ORDER BY location, date;


-- 2. Total cases vs total deaths: likelihood of dying if you contract COVID in South Africa
-- FIX: cast to FLOAT before dividing. Integer (or text) columns otherwise give 0 or an error.
SELECT location, date, total_cases, total_deaths,
       CAST(total_deaths AS FLOAT) / NULLIF(CAST(total_cases AS FLOAT), 0) * 100 AS DeathPercentage
FROM PortfolioProject..CovidDeaths
WHERE location = 'South Africa'
ORDER BY date;


-- 3. Total cases vs population: share of the population with a reported infection
SELECT location, date, population, total_cases,
       CAST(total_cases AS FLOAT) / population * 100 AS PercentPopulationInfected
FROM PortfolioProject..CovidDeaths
WHERE location = 'South Africa'
ORDER BY date;


-- 4. Countries with the highest infection rate compared with population
SELECT location, population,
       MAX(CAST(total_cases AS FLOAT))              AS HighestInfectionCount,
       MAX(CAST(total_cases AS FLOAT) / population) * 100 AS PercentPopulationInfected
FROM PortfolioProject..CovidDeaths
WHERE continent IS NOT NULL
GROUP BY location, population
ORDER BY PercentPopulationInfected DESC;


-- 5. Countries with the highest death count per population
-- FIX: the first version was titled "per population" but only ranked raw death counts,
-- which favours large countries. Deaths per million is added.
SELECT location, population,
       MAX(CAST(total_deaths AS BIGINT))                            AS TotalDeathCount,
       MAX(CAST(total_deaths AS FLOAT)) / population * 1000000     AS DeathsPerMillion
FROM PortfolioProject..CovidDeaths
WHERE continent IS NOT NULL AND population >= 1000000
GROUP BY location, population
ORDER BY DeathsPerMillion DESC;


-- 6. Continents by total death count
-- FIX: MAX(total_deaths) grouped by continent returned the single worst *country* in each
-- continent. Take each country's latest total first, then sum per continent.
WITH CountryDeaths AS (
    SELECT continent, location, MAX(CAST(total_deaths AS BIGINT)) AS Deaths
    FROM PortfolioProject..CovidDeaths
    WHERE continent IS NOT NULL
    GROUP BY continent, location
)
SELECT continent, SUM(Deaths) AS TotalDeathCount
FROM CountryDeaths
GROUP BY continent
ORDER BY TotalDeathCount DESC;


-- 7. Global numbers
SELECT SUM(CAST(new_cases AS BIGINT))  AS total_cases,
       SUM(CAST(new_deaths AS BIGINT)) AS total_deaths,
       SUM(CAST(new_deaths AS FLOAT)) / NULLIF(SUM(CAST(new_cases AS FLOAT)), 0) * 100 AS DeathPercentage
FROM PortfolioProject..CovidDeaths
WHERE continent IS NOT NULL;


-- 8. Population vs vaccinations: rolling count of doses
-- FIX 1: the window was PARTITION BY location, date with no ORDER BY, so it never rolled;
--        each row only showed that day's doses. It now accumulates by date per country.
-- FIX 2: CONVERT(int, ...) overflows above 2.1 billion (India, China): use BIGINT.
-- NOTE:  this counts doses, not people, and daily figures are missing on many days for some
--        countries (for South Africa the daily sum captures only 48% of reported doses).
SELECT dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations,
       SUM(CONVERT(BIGINT, vac.new_vaccinations))
           OVER (PARTITION BY dea.location ORDER BY dea.date) AS RollingDoses
FROM PortfolioProject..CovidDeaths dea
JOIN PortfolioProject..CovidVaccinations vac
  ON dea.location = vac.location AND dea.date = vac.date
WHERE dea.continent IS NOT NULL
ORDER BY dea.location, dea.date;


-- 9. Same calculation with a CTE, to use the rolling total in a further calculation
WITH PopvsVac (continent, location, date, population, new_vaccinations, RollingDoses) AS (
    SELECT dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations,
           SUM(CONVERT(BIGINT, vac.new_vaccinations))
               OVER (PARTITION BY dea.location ORDER BY dea.date)
    FROM PortfolioProject..CovidDeaths dea
    JOIN PortfolioProject..CovidVaccinations vac
      ON dea.location = vac.location AND dea.date = vac.date
    WHERE dea.continent IS NOT NULL
)
SELECT *, CAST(RollingDoses AS FLOAT) / population * 100 AS DosesPer100People
FROM PopvsVac;


-- 10. Same calculation with a temp table
DROP TABLE IF EXISTS #PercentPopulationVaccinated;
CREATE TABLE #PercentPopulationVaccinated (
    Continent        NVARCHAR(255),
    Location         NVARCHAR(255),
    Date             DATETIME,
    Population       NUMERIC,
    New_vaccinations NUMERIC,
    RollingDoses     NUMERIC
);

INSERT INTO #PercentPopulationVaccinated
SELECT dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations,
       SUM(CONVERT(BIGINT, vac.new_vaccinations))
           OVER (PARTITION BY dea.location ORDER BY dea.date)
FROM PortfolioProject..CovidDeaths dea
JOIN PortfolioProject..CovidVaccinations vac
  ON dea.location = vac.location AND dea.date = vac.date
WHERE dea.continent IS NOT NULL;

SELECT *, RollingDoses / Population * 100 AS DosesPer100People
FROM #PercentPopulationVaccinated;


-- 11. A view for later visualisation (e.g. Tableau)
GO
CREATE OR ALTER VIEW PopulationVaccinated AS
SELECT dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations,
       SUM(CONVERT(BIGINT, vac.new_vaccinations))
           OVER (PARTITION BY dea.location ORDER BY dea.date) AS RollingDoses
FROM PortfolioProject..CovidDeaths dea
JOIN PortfolioProject..CovidVaccinations vac
  ON dea.location = vac.location AND dea.date = vac.date
WHERE dea.continent IS NOT NULL;
GO

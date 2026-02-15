**COVID 19 Data Exploration in SQL**

**Project Overview**
This project explores global COVID 19 data using SQL to uncover key insights about infections, deaths, and vaccination progress across countries and continents. The analysis focuses on identifying trends, calculating critical metrics, and preparing data suitable for visualization tools such as Power BI or Tableau.
The dataset contains daily records of COVID 19 cases, deaths, population figures, and vaccination statistics.


**Objectives**
•	Analyze total cases and deaths over time
•	Compare infection rates relative to population size
•	Identify countries with the highest infection and death counts
•	Evaluate global trends in new cases and deaths
•	Measure vaccination progress using rolling totals
•	Prepare clean datasets for dashboards and reporting


**Dataset Description**
Two primary tables were used:

1. CovidDeaths
Contains information about:
•	Location (country/region)
•	Date
•	Total cases and new cases
•	Total deaths and new deaths
•	Population
•	Continent

2. CovidVaccinations
Contains vaccination data including:
•	Location
•	Date
•	New vaccinations administered


**Key Analyses & Findings**
**Infection vs Death Analysis**
Calculated the percentage of deaths among confirmed cases to understand the severity of outbreaks in different countries.
Insight: Countries experienced varying fatality rates, influenced by healthcare capacity, reporting standards, and demographic factors.


**Infection Rate vs Population**
Measured how much of each country’s population was infected over time.
Insight: Smaller countries often showed higher infection percentages even when absolute case numbers were lower.


**Countries with Highest Infection Rates**
Identified countries where the largest share of the population was infected.
Insight: Several countries reached infection levels affecting a significant portion of their populations.


**Countries with Highest Death Counts**
Ranked countries by total reported COVID 19 deaths.
Insight: Larger populations tended to have higher total deaths, highlighting the importance of analyzing per capita metrics.


**Global Trends Over Time**
Aggregated daily global new cases and deaths to observe pandemic waves.
Insight: Distinct surges occurred at different periods, reflecting variants, policy changes, and vaccination rollouts.


**Vaccination Progress Analysis**
Joined death and vaccination tables to compute rolling totals of vaccinations per country.
A window function was used to calculate cumulative vaccinations over time.
Insight: Vaccination uptake varied significantly between countries, with some achieving rapid coverage while others lagged.


**Technical Approach**
Key SQL techniques used in this project include:
•	Joins (combining deaths and vaccination data)
•	Aggregate functions (SUM, MAX)
•	Window functions for running totals
•	Common Table Expressions (CTEs)
•	Temporary tables
•	Views for reusable analysis datasets
•	Data filtering and ordering
•	Percentage calculations


**Example Metrics Produced**
•	Death Percentage = Total Deaths / Total Cases × 100
•	Infection Rate = Total Cases / Population × 100
•	Vaccination Coverage = Rolling Vaccinations / Population × 100


**Data Preparation**
A SQL view was created to store vaccination progress by country and date. 


**Tools & Technologies**
•	Microsoft SQL Server (T SQL)
•	Relational databases
•	Data analysis techniques


**Conclusion**
This project demonstrates how SQL can be used to transform raw pandemic data into meaningful insights. By combining multiple analytical techniques, the analysis highlights global patterns in infections, mortality, and vaccination efforts.


**Author**
Vernon Marubini
Data Analyst

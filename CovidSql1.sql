-- ================================================
-- COVID DATA EXPLORATION
-- ================================================

-- 1. Full Data (countries only, no continent aggregates)
SELECT *
FROM portfolio_project..CovidDeaths
WHERE continent IS NOT NULL
ORDER BY 3, 4

-- 2. Key Columns Overview
SELECT location, date, total_cases, new_cases, total_deaths, population
FROM portfolio_project..CovidDeaths
WHERE continent IS NOT NULL
ORDER BY 1, 2

-- 3. Total Cases vs Total Deaths (Egypt)
-- Shows likelihood of dying if you contract COVID in Egypt
SELECT location, date, total_cases, total_deaths, 
       (CAST(total_deaths AS FLOAT) / CAST(total_cases AS FLOAT)) * 100 AS DeathPercentage
FROM portfolio_project..CovidDeaths
WHERE location LIKE '%egypt%'
  AND total_cases IS NOT NULL
  AND total_deaths IS NOT NULL
ORDER BY 1, 2

-- 4. Total Cases vs Population (Egypt)
-- Shows what percentage of population got COVID
SELECT location, date, population, total_cases, 
       (CAST(total_cases AS FLOAT) / population) * 100 AS PercentPopulationInfected
FROM portfolio_project..CovidDeaths
WHERE location LIKE '%egypt%'
  AND total_cases IS NOT NULL
ORDER BY 1, 2

-- 5. Countries with Highest Infection Rate vs Population
SELECT location, population, 
       MAX(total_cases) AS HighestInfectionCount,
       MAX(CAST(total_cases AS FLOAT) / population) * 100 AS PercentPopulationInfected
FROM portfolio_project..CovidDeaths
WHERE continent IS NOT NULL
  AND population IS NOT NULL
GROUP BY location, population
ORDER BY PercentPopulationInfected DESC

-- 6. Highest Death Count by Continent
SELECT continent, MAX(CAST(total_deaths AS INT)) AS TotalDeathCount
FROM portfolio_project..CovidDeaths
WHERE continent IS not NULL 
GROUP BY continent
ORDER BY TotalDeathCount DESC


-- Showing continents with the highest death counts per population
SELECT continent, MAX(CAST(total_deaths AS INT)) AS TotalDeathCount
FROM portfolio_project..CovidDeaths
WHERE continent IS not NULL 
GROUP BY continent
ORDER BY TotalDeathCount DESC


-- Global numbers 
SELECT SUM(new_cases), SUM(CAST(new_deaths as int)), 
SUM(CAST(new_deaths as int)) /SUM(new_cases)*100 as DeathPercantage
FROM portfolio_project..CovidDeaths
--WHERE location LIKE '%egypt%'
   WHERE continent is not null
   --group by date
ORDER BY 1, 2


-- Looking at Total Population Vs Vaccinations

Select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations
, SUM(CONVERT(int, vac.new_vaccinations)) OVER (Partition by dea.Location ORDER by dea.location,
 dea.Date) as RollingPeopleVaccinated
-- , (RollingPeopleVaccinated/population)*100
From portfolio_project..CovidDeaths dea
Join portfolio_project..CovidVacc vac
    on dea.location = vac.location
	and dea.date = vac.date
where dea.continent is not null AND dea.continent != ''
order by 2,3


-- Use CTE

with PopvsVac (Continent, Location, Date, population, new_vaccinations, RollingPeopleVaccinated)
as
(
Select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations
, SUM(CONVERT(int, vac.new_vaccinations)) OVER (Partition by dea.Location ORDER by dea.location,
 dea.Date) as RollingPeopleVaccinated
-- , (RollingPeopleVaccinated/population)*100
From portfolio_project..CovidDeaths dea
Join portfolio_project..CovidVacc vac
    on dea.location = vac.location
	and dea.date = vac.date
where dea.continent is not null AND dea.continent != ''
--order by 2,3
)
Select* , (RollingPeopleVaccinated/population)*100
FROM PopvsVac


DROP TABLE IF EXISTS #PercentPopulationVaccinated;

CREATE TABLE #PercentPopulationVaccinated
(
    continent nvarchar(255),
    location nvarchar(255),
    Date datetime,
    population numeric,
    New_vaccinations numeric,
    RollingPeopleVaccinated numeric
)

INSERT INTO #PercentPopulationVaccinated
SELECT 
    dea.continent, 
    dea.location, 
    dea.date, 
    dea.population, 
    TRY_CONVERT(numeric, vac.new_vaccinations),
    SUM(TRY_CONVERT(int, vac.new_vaccinations)) OVER (
        Partition by dea.Location 
        ORDER by dea.location, dea.Date
    ) as RollingPeopleVaccinated
FROM portfolio_project..CovidDeaths dea
JOIN portfolio_project..CovidVacc vac
    ON dea.location = vac.location
    AND dea.date = vac.date
WHERE dea.continent is not null AND dea.continent != ''

SELECT *, (RollingPeopleVaccinated/population)*100
FROM #PercentPopulationVaccinated


-- Creating View to store data for later Visualizations

CREATE VIEW PercentPopulationVaccinated as
SELECT
    dea.continent,
    dea.location,
    dea.date,
    dea.population,
    TRY_CONVERT(numeric, vac.new_vaccinations) AS New_Vaccinations,
    SUM(TRY_CONVERT(int, vac.new_vaccinations)) OVER (
        Partition by dea.Location
        ORDER by dea.location, dea.Date
    ) as RollingPeopleVaccinated
FROM portfolio_project..CovidDeaths dea
JOIN portfolio_project..CovidVacc vac
    ON dea.location = vac.location
    AND dea.date = vac.date
WHERE dea.continent is not null AND dea.continent != ''


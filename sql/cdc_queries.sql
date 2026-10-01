--Create tables to query. I used pgAdmin 4 to create tables and upload csv files to them.

CREATE TABLE cdc_underlying_cause_of_death (
    state VARCHAR(100),
    year INTEGER,
    deaths BIGINT,
    population BIGINT,
    crude_rate NUMERIC(10, 2)
);

CREATE TABLE state_region_lookup (
    state VARCHAR(100),
    census_region VARCHAR(10),
    census_division VARCHAR(50)
);

CREATE TABLE specific_causes (
    state VARCHAR(100),
    year INTEGER,
 	cause VARCHAR(200),
    deaths BIGINT,
    population BIGINT,
    crude_rate NUMERIC(10, 2)
);

-- Q1: Find the states and years that have crude rates (deaths per 100k) higher than the overall average crude rate.

SELECT state, year, crude_rate
FROM cdc_underlying_cause_of_death
WHERE crude_rate > (SELECT AVG(crude_rate) death_rate 
	FROM cdc_underlying_cause_of_death);

-- Q2a: Cause-specific deaths as a share of total. These are the cause-specific deaths that are greater in percentage compared to the average percentage for the cause-specific death

SELECT s.state, s.year, s.cause, s.deaths, c.deaths AS total_deaths, ROUND(s.deaths * 1.0/c.deaths *100, 2) AS pct_deaths
FROM specific_causes s
JOIN cdc_underlying_cause_of_death c
ON c.state = s.state AND c.year = s.year
WHERE (100.0 * s.deaths/c.deaths) > (SELECT AVG(100 * s2.deaths/c2.deaths)
	FROM specific_causes s2
	JOIN cdc_underlying_cause_of_death c2
	ON c2.state = s2.state AND c2.year = s2.year
	WHERE s2.cause = s.cause
);

-- Q2b: This is Q2a rewritten as a CTE to also show the avg percent of cause-specific deaths being compared to

WITH pct_calc AS (
    SELECT s.state, s.year, s.cause, s.deaths, t.deaths AS total_deaths,
           (100.0 * s.deaths / t.deaths) AS pct_of_total
    FROM specific_causes s
    JOIN cdc_underlying_cause_of_death t ON s.state = t.state AND s.year = t.year
),
cause_avg AS (
    SELECT cause, AVG(pct_of_total) AS avg_pct_for_cause
    FROM pct_calc
    GROUP BY cause
)
SELECT p.*, c.avg_pct_for_cause
FROM pct_calc p
JOIN cause_avg c ON p.cause = c.cause
WHERE p.pct_of_total > c.avg_pct_for_cause
ORDER BY p.cause, p.pct_of_total DESC;

-- Q3a: Find states whose cause of death exceeded their own historical average deaths

SELECT state, year, cause, deaths
FROM specific_causes s
WHERE deaths > (SELECT AVG(deaths) avg_deaths
	FROM specific_causes
	WHERE (state = s.state) AND (cause = s.cause)
)
ORDER BY deaths DESC;

-- Q3b: This is Q3a rewritten as a CTE to also show the average number of deaths by cause and state.

WITH avg_spec_death_cause AS (
	SELECT AVG(deaths) avg_deaths, state, cause
	FROM specific_causes
	GROUP BY state, cause)
SELECT a.*, s.year, s.deaths
FROM specific_causes s
JOIN avg_spec_death_cause a
ON a.state = s.state AND a.cause = s.cause
WHERE s.deaths > a.avg_deaths
ORDER BY a.avg_deaths DESC, s.deaths DESC;

-- Q4: Find states that belong to the census division with the highest crude rate (deaths per 100k)

SELECT state
FROM state_region_lookup
WHERE census_division = (
	SELECT s.census_division
	FROM cdc_underlying_cause_of_death c
	JOIN state_region_lookup s
	ON c.state = s.state
	GROUP BY s.census_division
	ORDER BY AVG(c.crude_rate) DESC
	LIMIT 1
);

-- Q5: Window function that finds the 3 year rolling-average per state and cause

SELECT state, year, cause, deaths,
       AVG(deaths) OVER (PARTITION BY state, cause ORDER BY year
           ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
       ) AS rolling_3yr_avg
FROM specific_causes;

-- Q6: Window function that finds the year-over-year change in deaths by cause on a national level

WITH national AS (
	SELECT cause, year, SUM(deaths) AS deaths
	FROM specific_causes
	GROUP BY cause, year
)
SELECT cause, year, deaths,
deaths - LAG(deaths) OVER (PARTITION BY cause ORDER BY year) AS yoy_change,
	ROUND(100*(deaths - LAG(deaths) OVER (PARTITION BY cause ORDER BY year))*1.00/
	LAG(deaths) OVER (PARTITION BY cause ORDER BY year), 2) AS pct_change
FROM national;

-- Q7: Window function that finds year-over-year change in deaths by cause and state

SELECT state, year, cause, deaths,
	deaths - LAG(deaths) OVER (PARTITION BY state, cause ORDER BY year) AS yoy_change,
	ROUND(100*(deaths - LAG(deaths) OVER (PARTITION BY state, cause ORDER BY year))*1.00/
	LAG(deaths) OVER (PARTITION BY state, cause ORDER BY year), 2) AS pct_change
FROM specific_causes;

-- Q8: Window function that ranks states by year and cause based on the crude rates (deaths per 100k). This shows the states that were worst hit by a cause

SELECT state, year, cause, crude_rate,
	RANK() OVER (PARTITION BY year, cause ORDER BY crude_rate DESC) AS rank_in_year
FROM specific_causes;

-- Q9: This shows each region's share of national deaths

SELECT s.census_region, c.state, c.year, c.deaths,
	SUM(c.deaths) OVER (PARTITION BY s.census_region, c.year) AS region_total,
	ROUND(c.deaths * 1.00 / SUM(c.deaths) OVER (PARTITION BY c.year) * 100, 2) AS pct_of_national
FROM cdc_underlying_cause_of_death c
JOIN state_region_lookup s
ON s.state = c.state;

-- Q10: Window function that shows the cumulative deaths over time based on state and cause.

SELECT state, year, cause, deaths,
	SUM(deaths) OVER (PARTITION BY state, cause ORDER BY year ROWS UNBOUNDED PRECEDING) AS cumulative_deaths
FROM specific_causes;
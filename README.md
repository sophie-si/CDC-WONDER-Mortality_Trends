# CDC WONDER - Mortality Trends by Specific Causes (2018-2024)
This project examines CDC mortality data from four major causes of death in the U.S. from 2018-2024 to identify mortality trends.<br>

Question: How has U.S. mortality from four major causes of death shifted from 2018 to 2024?<br>

![CDC Analysis Dashboard](dashboard/dashboard.png)<br>

## Data sources
CDC Data Source: https://wonder.cdc.gov/<br>

Export Settings:<br>
"Underlying Cause of Death, 2018-2024, Single Race" was the specific dataset used from CDC WONDER. On the dataset's page, use "Request Form" to extract the data with the specified parameters below for grouping the variables:<br>

* CDC Total Deaths - group by State, Year<br>
* CDC Deaths by Specific Causes - group by State, Year, and ICD-10 113 Cause List (Malignant neoplasms (C00-C97), Major cardiovascular diseases (I00-I78), Influenza and pneumonia (J09-J18), COVID-19 (U07.1))<br>

CDC Data Usage Terms: https://wonder.cdc.gov/datause.html#<br>

state_region_lookup.csv - Reference table of U.S. Census Bureau regions/divisions<br>
Census Bureau Regions/Divisions Source: https://www2.census.gov/geo/docs/maps-data/maps/reg_div.txt<br>

## Tools

PostgreSQL, Python (pandas), Power BI<br>

SQL skills shown: joins, correlated subqueries, CTEs, LAG, RANK, rolling and cumulative window functions<br>
cdc_queries.sql<br>

## Key findings

1. COVID-19 deaths rose 18.83% nationally in 2021.<br>
2. The South consistently accounted for around 40% of national deaths from 2018-2024.<br>
3. Major cardiovascular disease is the leading cause of death out of the four, exceeding the next-highest cause 1.1x to 1.9x.<br>
4. West Virginia has the highest crude rate (deaths per 100k) for 6 out of 7 years.<br>

## Limitations

Crude rates aren't age-adjusted, COVID-19 data starts in 2020, the rolling averages use partial windows early on, and CDC WONDER suppresses small counts.<br>

## How to reproduce

Run the first few cells in clean_cdc_tables.ipynb to clean up the CDC csv files and then run cdc_queries.sql to query the files. Then, run the cells indicated in the notebook to replicate the queries and export them as csv files for Power BI.<br>
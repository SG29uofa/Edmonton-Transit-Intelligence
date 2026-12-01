# Edmonton Transit Intelligence

## Project Overview

The purpose of this project was to understand the availability of public transit services across different neighborhoods in Edmonton. I wanted to identify neighborhoods with limited transit accessibility and understand how transit services change between weekdays, weekends and holiday periods.

This project combines data analysis, SQL, geospatial analysis and data visualization to identify potential transit service gaps.

## Tools and Technologies

- Python – Data cleaning, preparation and validation
- MySQL – Database management and data analysis
- GeoPandas – Geospatial analysis
- ArcGIS Online – Geographical visualization
- Tableau – Interactive dashboard and reporting

## Dashboard

![Edmonton Transit Dashboard](Tableau/Edmonton_Transit_Dashboard.png)

## Project Scope

| Description | Count |
|---|---:|
| Total database records | 3,901,185 |
| Transit routes | 184 |
| Bus routes | 181 |
| LRT routes | 3 |
| Scheduled trip records | 103,908 |
| Transit stops | 5,331 |
| Neighborhoods | 403 |
| Service days | 83 |

The transit schedule used for this analysis covers November 16, 2026 to February 6, 2027.

## Data Preparation and Validation

Python was used to clean and prepare the datasets before importing them into MySQL.

Some of the important data validation checks performed were:

- Identifying missing values and duplicate records.
- Validating relationships between different datasets.
- Filtering transit records specific to Edmonton Transit Service.
- Identifying missing population records.
- Validating geographical coordinates and neighborhood boundaries.

Out of 5,331 transit stops, 5,328 were matched with Edmonton neighborhood boundaries. The remaining 3 stops were located outside the boundaries.

Population information was available for 278 out of 403 neighborhoods. Missing population values were retained instead of replacing them with zero.

## SQL Analysis

Seven tables were created in MySQL with more than 3.9 million records.

SQL was used to analyze daily scheduled trips, weekday and weekend service frequency, holiday schedules, route-level service frequency and boarding opportunities at different transit stops.

During the analysis, I noticed that the holiday period was affecting the average weekday service frequency. Therefore, regular weekdays and holiday weekdays were analyzed separately.

I also experienced performance issues while running queries on large tables. Query execution plans and indexing were used to address this issue.

A SQL view was created to generate the final stop-level service summary for further geospatial analysis.

## Geospatial Analysis

GeoPandas was used to perform spatial joins and calculate transit accessibility using 400m and 800m buffers around active transit stops.

The coordinate system was transformed to NAD83 / UTM Zone 12N to perform distance and area calculations in meters.

Overlapping buffers were combined to avoid calculating the same geographical area multiple times.

Population-normalized metrics were also calculated to compare transit service availability across different neighborhoods.

ArcGIS Online was used to create eight geographical maps for service frequency, accessibility and potential service gaps.

### Weekday Service Frequency

![Weekday Service Frequency](GIS/Weekday%20Service%20Frequency.png)

### Weekend Service Frequency

![Weekend Service Frequency](GIS/Weekend%20Service%20Frequency.png)

### Weekday 400m Accessibility

![Weekday 400m Accessibility](GIS/Weekday%20400m%20Accessibility.png)

### Weekday 800m Accessibility

![Weekday 800m Accessibility](GIS/Weekday%20800m%20Accessibility.png)

### Weekend 400m Accessibility

![Weekend 400m Accessibility](GIS/Weekend%20400m%20Accessibility.png)

### Weekend 800m Accessibility

![Weekend 800m Accessibility](GIS/Weekend%20800m%20Accessibility.png)

### Potential Service Gaps

![Potential Service Gaps](GIS/Potential%20Service%20Gaps.png)

### Weekend Accessibility Reduction

![Weekend Accessibility Reduction](GIS/Weekend%20Accessibility%20Reduction.png)

## Key Findings

- Average scheduled trips were approximately 39.1% lower on Saturdays and 47.7% lower on Sundays compared to regular weekdays.
- Average scheduled trips during holiday weekdays were approximately 19.7% lower compared to regular weekdays.
- Christmas Day had approximately 73% fewer scheduled trips compared to a typical Friday.
- There were 5,308 active transit stops during regular weekdays compared to 4,727 during weekends.
- Average daily boarding opportunities across all transit stops decreased by approximately 38.8% during weekends.
- 12 populated neighborhoods were identified with less than 25% geographical coverage within 800m of an active weekday transit stop.
- These 12 neighborhoods had a combined population of 11,705 based on the 2021 census.
- Cameron Heights, Trumpeter Area and Starling accounted for approximately 54.4% of the combined population.

### Average Daily Scheduled Trips

| Service Period | Average Daily Trips |
|---|---:|
| Regular Weekday | 11,222 |
| Saturday | 6,834 |
| Sunday | 5,869 |
| Holiday Weekday | 9,011 |
| Christmas Day | 3,027 |
| New Year's Day | 5,871 |

### Geographical Accessibility

| Distance | Weekday | Weekend |
|---|---:|---:|
| 400m | 76.18% | 71.00% |
| 800m | 90.12% | 87.71% |

These values represent average neighborhood area coverage, with each neighborhood given equal weight. They do not represent the percentage of residents having access to transit.

## Recommendations

- Further investigate neighborhoods with limited transit accessibility.
- Review weekend service availability in neighborhoods with significant reduction in coverage.
- Analyze actual passenger ridership before making changes to transit schedules.
- Consider updated population data, residential locations and walking routes for future analysis.
- Maintain separate service benchmarks for regular weekdays and holiday periods.

## Limitations

- The analysis is based on scheduled transit services and not actual vehicle movements or passenger ridership.
- Population data is based on the 2021 census and may not represent the current population.
- Population information was unavailable for 125 neighborhoods.
- Accessibility is calculated using straight-line distances and does not consider actual walking routes or physical barriers.
- The original coordinate system of the neighborhood boundaries was inferred from the coordinate values.
- The 25% accessibility threshold was selected for this project and is not an official transit service standard.

## Repository Structure

| Folder | Description |
|---|---|
| Python | Data preparation and geospatial analysis |
| SQL | Database creation, validation and transit analysis |
| GIS | ArcGIS service frequency and accessibility maps |
| Tableau | Final dashboard |
| Report | Detailed project report |

Raw and processed datasets are not included in this repository.

## Project Report

[View Detailed Project Report](Report/Edmonton_Transit_Intelligence_Report.pdf)

## Data Acknowledgement

Transit schedule, neighborhood boundaries and census population data were obtained from the City of Edmonton.

This is an independent portfolio project and is not affiliated with or endorsed by the City of Edmonton.

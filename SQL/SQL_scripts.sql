CREATE DATABASE Edmonton_Transit_Intelligence;
USE Edmonton_Transit_Intelligence;
CREATE TABLE ets_routes (
    route_id VARCHAR(20) PRIMARY KEY,
    agency_id INT,
    route_short_name VARCHAR(20),
    route_long_name VARCHAR(255),
    route_type INT,
    route_color VARCHAR(10),
    route_text_color VARCHAR(10)
);

SELECT COUNT(*) AS total_routes
FROM ets_routes;

SELECT route_type, COUNT(*) AS total_routes
FROM ets_routes
GROUP BY route_type;

SELECT *
FROM ets_routes
LIMIT 5;

CREATE TABLE ets_trips (
    route_id VARCHAR(20) NOT NULL,
    service_id VARCHAR(100),
    trip_id VARCHAR(30) PRIMARY KEY,
    trip_headsign VARCHAR(255),
    direction_id INT,
    block_id VARCHAR(50),
    shape_id VARCHAR(100),
    wheelchair_accessible INT,
    bikes_allowed INT,
    FOREIGN KEY (route_id) REFERENCES ets_routes(route_id)
);

DESCRIBE ets_trips;

SELECT COUNT(*) AS total_trips
FROM ets_trips;

SELECT COUNT(DISTINCT route_id) AS unique_routes
FROM ets_trips;

SELECT wheelchair_accessible, COUNT(*) AS total_trips
FROM ets_trips
GROUP BY wheelchair_accessible;

SELECT bikes_allowed, COUNT(*) AS total_trips
FROM ets_trips
GROUP BY bikes_allowed;

SELECT COUNT(*) AS unmatched_routes
FROM ets_trips t
LEFT JOIN ets_routes r
ON t.route_id = r.route_id
WHERE r.route_id IS NULL;

CREATE TABLE ets_calendar (
    service_id VARCHAR(100) NOT NULL,
    date DATE NOT NULL,
    exception_type INT,
    day VARCHAR(15),
    PRIMARY KEY (service_id, date)
);

SELECT COUNT(*) AS total_records
FROM ets_calendar;

SELECT COUNT(DISTINCT date) AS operating_days
FROM ets_calendar;

SELECT MIN(date) AS start_date,
       MAX(date) AS end_date
FROM ets_calendar;

SELECT exception_type, COUNT(*) AS total_records
FROM ets_calendar
GROUP BY exception_type;

SELECT COUNT(*) AS unmatched_trips
FROM ets_trips t
WHERE NOT EXISTS (
    SELECT 1
    FROM ets_calendar c
    WHERE c.service_id = t.service_id
);

CREATE TABLE ets_stops (
    stop_id VARCHAR(30) PRIMARY KEY,
    stop_code VARCHAR(30),
    stop_name VARCHAR(255),
    stop_lat DECIMAL(10,7),
    stop_lon DECIMAL(10,7),
    zone_id VARCHAR(30),
    location_type INT,
    parent_station VARCHAR(30),
    level_id VARCHAR(30),
    wheelchair_boarding INT,
    preferred VARCHAR(20),
    platform_code VARCHAR(30)
);


SELECT COUNT(*) AS total_stops
FROM ets_stops;

SELECT wheelchair_boarding, COUNT(*) AS total_stops
FROM ets_stops
GROUP BY wheelchair_boarding;

SELECT location_type, COUNT(*) AS total_stops
FROM ets_stops
GROUP BY location_type;

SELECT COUNT(*) AS missing_coordinates
FROM ets_stops
WHERE stop_lat IS NULL OR stop_lon IS NULL;

SELECT MIN(stop_lat) AS min_latitude,
       MAX(stop_lat) AS max_latitude,
       MIN(stop_lon) AS min_longitude,
       MAX(stop_lon) AS max_longitude
FROM ets_stops;


CREATE TABLE ets_stop_times (
    trip_id VARCHAR(30) NOT NULL,
    arrival_time TIME,
    departure_time TIME,
    stop_id VARCHAR(30) NOT NULL,
    stop_sequence INT NOT NULL,
    stop_headsign VARCHAR(255),
    pickup_type INT,
    drop_off_type INT,
    timepoint INT,
    PRIMARY KEY (trip_id, stop_sequence),
    FOREIGN KEY (trip_id) REFERENCES ets_trips(trip_id),
    FOREIGN KEY (stop_id) REFERENCES ets_stops(stop_id)
);

SELECT COUNT(*) AS total_records
FROM ets_stop_times;

SELECT COUNT(DISTINCT trip_id) AS unique_trips,
       COUNT(DISTINCT stop_id) AS unique_stops
FROM ets_stop_times;

SELECT MIN(departure_time) AS earliest_departure,
       MAX(departure_time) AS latest_departure
FROM ets_stop_times;

SELECT COUNT(*) AS unmatched_trips
FROM ets_stop_times s
LEFT JOIN ets_trips t
ON s.trip_id = t.trip_id
WHERE t.trip_id IS NULL;

SELECT COUNT(*) AS unmatched_stops
FROM ets_stop_times s
LEFT JOIN ets_stops st
ON s.stop_id = st.stop_id
WHERE st.stop_id IS NULL;

SELECT pickup_type, COUNT(*) AS total_records
FROM ets_stop_times
GROUP BY pickup_type;

CREATE TABLE ets_shapes (
    shape_id VARCHAR(100) NOT NULL,
    shape_pt_lat DECIMAL(10,7),
    shape_pt_lon DECIMAL(10,7),
    shape_pt_sequence INT NOT NULL,
    PRIMARY KEY (shape_id, shape_pt_sequence)
);

SELECT COUNT(*) AS total_records,
       COUNT(DISTINCT shape_id) AS unique_shapes
FROM ets_shapes;

SELECT MIN(shape_pt_lat) AS min_latitude,
       MAX(shape_pt_lat) AS max_latitude,
       MIN(shape_pt_lon) AS min_longitude,
       MAX(shape_pt_lon) AS max_longitude
FROM ets_shapes;

SELECT COUNT(*) AS missing_coordinates
FROM ets_shapes
WHERE shape_pt_lat IS NULL
   OR shape_pt_lon IS NULL;


SELECT COUNT(*) AS unmatched_trips
FROM ets_trips
WHERE shape_id NOT IN (
    SELECT DISTINCT shape_id
    FROM ets_shapes
);

CREATE TABLE neighbourhood_population (
    geometry LONGTEXT,
    neighbourhood_name VARCHAR(255),
    neighbourhood_id VARCHAR(20) PRIMARY KEY,
    display_name VARCHAR(255),
    description TEXT,
    population INT,
    ward VARCHAR(100),
    population_available BOOLEAN
);

SELECT COUNT(*) AS total_neighbourhoods
FROM neighbourhood_population;

SELECT population_available,
       COUNT(*) AS total_neighbourhoods
FROM neighbourhood_population
GROUP BY population_available;

SELECT SUM(population) AS total_population
FROM neighbourhood_population;

SELECT COUNT(*) AS missing_population
FROM neighbourhood_population
WHERE population IS NULL;

SELECT COUNT(*) AS inconsistent_records
FROM neighbourhood_population
WHERE (population_available = 1 AND population IS NULL)
   OR (population_available = 0 AND population IS NOT NULL)
   OR population_available IS NULL;
   
SELECT COUNT(*) AS missing_geometry
FROM neighbourhood_population
WHERE geometry IS NULL OR geometry = '';

SELECT c.date,
       c.day,
       COUNT(t.trip_id) AS scheduled_trips
FROM ets_calendar c
JOIN ets_trips t
    ON c.service_id = t.service_id
GROUP BY c.date, c.day
ORDER BY c.date;

WITH daily_trips AS (
    SELECT c.date,
           c.day,
           COUNT(t.trip_id) AS scheduled_trips
    FROM ets_calendar c
    JOIN ets_trips t
        ON c.service_id = t.service_id
    GROUP BY c.date, c.day
)
SELECT day,
       COUNT(*) AS operating_days,
       ROUND(AVG(scheduled_trips), 2) AS avg_daily_trips,
       MIN(scheduled_trips) AS min_daily_trips,
       MAX(scheduled_trips) AS max_daily_trips
FROM daily_trips
GROUP BY day
ORDER BY FIELD(day, 'Monday', 'Tuesday', 'Wednesday',
               'Thursday', 'Friday', 'Saturday', 'Sunday');
               
SELECT c.date,
       c.day,
       COUNT(t.trip_id) AS scheduled_trips
FROM ets_calendar c
JOIN ets_trips t
    ON c.service_id = t.service_id
WHERE c.day = 'Friday'
GROUP BY c.date, c.day
ORDER BY scheduled_trips ASC;

SELECT c.date,
       c.day,
       COUNT(t.trip_id) AS scheduled_trips
FROM ets_calendar c
JOIN ets_trips t
    ON c.service_id = t.service_id
WHERE c.day IN ('Monday', 'Tuesday', 'Wednesday',
                'Thursday', 'Friday')
GROUP BY c.date, c.day
HAVING COUNT(t.trip_id) < 11000
ORDER BY c.date;

WITH daily_trips AS (
    SELECT c.date,
           c.day,
           COUNT(t.trip_id) AS scheduled_trips
    FROM ets_calendar c
    JOIN ets_trips t
        ON c.service_id = t.service_id
    WHERE c.day IN ('Monday', 'Tuesday', 'Wednesday',
                    'Thursday', 'Friday')
    GROUP BY c.date, c.day
)
SELECT
    CASE
        WHEN date BETWEEN '2026-12-21' AND '2027-01-01'
        THEN 'Holiday Period'
        ELSE 'Regular Weekday'
    END AS service_category,
    COUNT(*) AS operating_days,
    ROUND(AVG(scheduled_trips), 2) AS avg_daily_trips,
    MIN(scheduled_trips) AS min_daily_trips,
    MAX(scheduled_trips) AS max_daily_trips
FROM daily_trips
GROUP BY service_category;

SELECT
    CASE
        WHEN r.route_type = 3 THEN 'Bus'
        WHEN r.route_type = 0 THEN 'LRT'
    END AS transit_mode,
    COUNT(*) AS total_scheduled_trips,
    ROUND(COUNT(*) / COUNT(DISTINCT c.date), 2) AS avg_daily_trips,
    COUNT(DISTINCT r.route_id) AS active_routes,
    COUNT(DISTINCT c.date) AS operating_days
FROM ets_calendar c
JOIN ets_trips t
    ON c.service_id = t.service_id
JOIN ets_routes r
    ON t.route_id = r.route_id
WHERE c.day IN ('Monday', 'Tuesday', 'Wednesday',
                'Thursday', 'Friday')
AND c.date NOT BETWEEN '2026-12-21' AND '2027-01-01'
GROUP BY transit_mode;

SELECT route_id,
       route_short_name,
       route_long_name
FROM ets_routes
WHERE route_type = 3
AND route_id NOT IN (
    SELECT DISTINCT t.route_id
    FROM ets_trips t
    JOIN ets_calendar c
        ON t.service_id = c.service_id
    WHERE c.day IN ('Monday', 'Tuesday', 'Wednesday',
                    'Thursday', 'Friday')
    AND c.date NOT BETWEEN '2026-12-21' AND '2027-01-01'
);

SELECT c.date,
       c.day,
       COUNT(t.trip_id) AS scheduled_trips
FROM ets_trips t
JOIN ets_calendar c
    ON t.service_id = c.service_id
WHERE t.route_id = '526'
GROUP BY c.date, c.day
ORDER BY c.date;

WITH route_service AS (
    SELECT r.route_id,
           r.route_short_name,
           r.route_long_name,
           r.route_type,
           COUNT(*) AS total_scheduled_trips,
           ROUND(COUNT(*) / 50, 2) AS avg_daily_trips,
           COUNT(DISTINCT c.date) AS operating_days
    FROM ets_calendar c
    JOIN ets_trips t
        ON c.service_id = t.service_id
    JOIN ets_routes r
        ON t.route_id = r.route_id
    WHERE c.day IN ('Monday', 'Tuesday', 'Wednesday',
                    'Thursday', 'Friday')
    AND c.date NOT BETWEEN '2026-12-21' AND '2027-01-01'
    GROUP BY r.route_id, r.route_short_name,
             r.route_long_name, r.route_type
)
SELECT *,
       DENSE_RANK() OVER (
           PARTITION BY route_type
           ORDER BY avg_daily_trips DESC
       ) AS service_rank
FROM route_service
ORDER BY route_type, service_rank;

SELECT r.route_id,
       r.route_short_name,
       r.route_long_name,
       COUNT(*) AS total_scheduled_trips,
       ROUND(COUNT(*) / 50, 2) AS avg_daily_trips,
       COUNT(DISTINCT c.date) AS operating_days
FROM ets_calendar c
JOIN ets_trips t
    ON c.service_id = t.service_id
JOIN ets_routes r
    ON t.route_id = r.route_id
WHERE r.route_type = 3
AND c.day IN ('Monday', 'Tuesday', 'Wednesday',
              'Thursday', 'Friday')
AND c.date NOT BETWEEN '2026-12-21' AND '2027-01-01'
GROUP BY r.route_id, r.route_short_name, r.route_long_name
ORDER BY avg_daily_trips ASC, r.route_id
LIMIT 10;

WITH first_stop AS (
    SELECT trip_id,
           MIN(stop_sequence) AS first_sequence
    FROM ets_stop_times
    GROUP BY trip_id
)
SELECT r.route_short_name,
       r.route_long_name,
       MIN(s.departure_time) AS earliest_departure,
       MAX(s.departure_time) AS latest_departure
FROM ets_trips t
JOIN ets_routes r
    ON t.route_id = r.route_id
JOIN ets_calendar c
    ON t.service_id = c.service_id
JOIN first_stop f
    ON t.trip_id = f.trip_id
JOIN ets_stop_times s
    ON f.trip_id = s.trip_id
    AND f.first_sequence = s.stop_sequence
WHERE r.route_id IN ('691', '675', '685')
AND c.day IN ('Monday', 'Tuesday', 'Wednesday',
              'Thursday', 'Friday')
AND c.date NOT BETWEEN '2026-12-21' AND '2027-01-01'
GROUP BY r.route_short_name, r.route_long_name;

WITH regular_services AS (
    SELECT service_id,
           COUNT(DISTINCT date) AS operating_days
    FROM ets_calendar
    WHERE day IN ('Monday', 'Tuesday', 'Wednesday',
                  'Thursday', 'Friday')
    AND date NOT BETWEEN '2026-12-21' AND '2027-01-01'
    GROUP BY service_id
)
SELECT HOUR(s.departure_time) AS service_hour,
       SUM(c.operating_days) AS total_boarding_opportunities,
       ROUND(SUM(c.operating_days) / 50, 2)
           AS avg_daily_boarding_opportunities
FROM ets_stop_times s
JOIN ets_trips t
    ON s.trip_id = t.trip_id
JOIN regular_services c
    ON t.service_id = c.service_id
WHERE s.pickup_type = 0
GROUP BY service_hour
ORDER BY service_hour;

EXPLAIN
WITH regular_services AS (
    SELECT service_id,
           COUNT(DISTINCT date) AS operating_days
    FROM ets_calendar
    WHERE day IN ('Monday', 'Tuesday', 'Wednesday',
                  'Thursday', 'Friday')
    AND date NOT BETWEEN '2026-12-21' AND '2027-01-01'
    GROUP BY service_id
)
SELECT HOUR(s.departure_time) AS service_hour,
       SUM(c.operating_days) AS total_boarding_opportunities,
       ROUND(SUM(c.operating_days) / 50, 2)
           AS avg_daily_boarding_opportunities
FROM ets_stop_times s
JOIN ets_trips t
    ON s.trip_id = t.trip_id
JOIN regular_services c
    ON t.service_id = c.service_id
WHERE s.pickup_type = 0
GROUP BY service_hour
ORDER BY service_hour;

SHOW INDEX FROM ets_trips;

CREATE INDEX idx_trips_service_id
ON ets_trips (service_id);
SHOW INDEX FROM ets_trips;

WITH regular_services AS (
    SELECT service_id,
           COUNT(DISTINCT date) AS operating_days
    FROM ets_calendar
    WHERE day IN ('Monday', 'Tuesday', 'Wednesday',
                  'Thursday', 'Friday')
    AND date NOT BETWEEN '2026-12-21' AND '2027-01-01'
    GROUP BY service_id
)
SELECT HOUR(s.departure_time) AS service_hour,
       SUM(c.operating_days) AS total_boarding_opportunities,
       ROUND(SUM(c.operating_days) / 50, 2)
           AS avg_daily_boarding_opportunities
FROM ets_stop_times s
JOIN ets_trips t
    ON s.trip_id = t.trip_id
JOIN regular_services c
    ON t.service_id = c.service_id
WHERE s.pickup_type = 0
GROUP BY service_hour
ORDER BY service_hour;

WITH regular_services AS (
    SELECT service_id,
           COUNT(DISTINCT date) AS operating_days
    FROM ets_calendar
    WHERE day IN ('Monday', 'Tuesday', 'Wednesday',
                  'Thursday', 'Friday')
    AND date NOT BETWEEN '2026-12-21' AND '2027-01-01'
    GROUP BY service_id
)
SELECT s.stop_id,
       COUNT(DISTINCT t.route_id) AS unique_routes,
       SUM(c.operating_days) AS total_boarding_opportunities,
       ROUND(SUM(c.operating_days) / 50, 2)
           AS avg_daily_boarding_opportunities
FROM ets_stop_times s
JOIN ets_trips t
    ON s.trip_id = t.trip_id
JOIN regular_services c
    ON t.service_id = c.service_id
WHERE s.pickup_type = 0
GROUP BY s.stop_id
ORDER BY avg_daily_boarding_opportunities DESC;

CREATE VIEW vw_stop_service_summary AS
WITH service_days AS (
    SELECT service_id,
           SUM(CASE
               WHEN day IN ('Monday', 'Tuesday', 'Wednesday',
                            'Thursday', 'Friday')
               AND date NOT BETWEEN '2026-12-21' AND '2027-01-01'
               THEN 1 ELSE 0
           END) AS weekday_days,
           SUM(CASE
               WHEN day IN ('Saturday', 'Sunday')
               THEN 1 ELSE 0
           END) AS weekend_days
    FROM ets_calendar
    GROUP BY service_id
),
stop_service AS (
    SELECT s.stop_id,
           SUM(c.weekday_days) AS weekday_boardings,
           SUM(c.weekend_days) AS weekend_boardings
    FROM ets_stop_times s
    JOIN ets_trips t
        ON s.trip_id = t.trip_id
    JOIN service_days c
        ON t.service_id = c.service_id
    WHERE s.pickup_type = 0
    GROUP BY s.stop_id
)
SELECT st.stop_id,
       st.stop_name,
       st.stop_lat,
       st.stop_lon,
       st.wheelchair_boarding,
       ROUND(COALESCE(ss.weekday_boardings, 0) / 50, 2)
           AS avg_weekday_boardings,
       ROUND(COALESCE(ss.weekend_boardings, 0) / 23, 2)
           AS avg_weekend_boardings
FROM ets_stops st
LEFT JOIN stop_service ss
    ON st.stop_id = ss.stop_id;
    
    
    
SELECT COUNT(*) AS total_stops,
       SUM(avg_weekday_boardings > 0) AS weekday_active_stops,
       SUM(avg_weekend_boardings > 0) AS weekend_active_stops,
       SUM(avg_weekday_boardings = 0) AS no_weekday_service,
       SUM(avg_weekend_boardings = 0) AS no_weekend_service,
       SUM(stop_lat IS NULL OR stop_lon IS NULL) AS missing_coordinates
FROM vw_stop_service_summary;


SELECT *
FROM vw_stop_service_summary
ORDER BY stop_id
LIMIT 10000;
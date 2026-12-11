-- Run after sql/01_schema_mysql.sql and the generated load file in MySQL Workbench.
-- This SELECT-only file is also executed without edits by the SQLite verifier.

-- export: data_quality
SELECT COUNT(*) AS observed_hours,
       MIN(service_date) AS first_date, MAX(service_date) AS last_date,
       COUNT(DISTINCT service_date) AS observed_dates,
       COUNT(DISTINCT service_date) * 24 - COUNT(*) AS gaps_vs_24h_per_date,
       SUM(total_rides) AS trips,
       SUM(CASE WHEN total_rides <> casual_rides + registered_rides THEN 1 ELSE 0 END) AS unreconciled_hours
FROM bike_hour;

-- export: hourly_profile
WITH ordered_hours AS (
    SELECT *, ROW_NUMBER() OVER (
        PARTITION BY working_day, hour_of_day ORDER BY total_rides, fact_id
    ) AS pos,
    COUNT(*) OVER (PARTITION BY working_day, hour_of_day) AS n
    FROM bike_hour
)
SELECT CASE WHEN working_day = 1 THEN 'Working day' ELSE 'Non-working day' END AS day_type,
       hour_of_day, COUNT(*) AS observed_hours,
       ROUND(AVG(1.0 * total_rides), 1) AS avg_trips,
       ROUND(AVG(1.0 * registered_rides), 1) AS avg_registered,
       ROUND(AVG(1.0 * casual_rides), 1) AS avg_casual,
       MIN(CASE WHEN 10 * pos >= 9 * n THEN total_rides END) AS p90_trips
FROM ordered_hours
GROUP BY working_day, hour_of_day
ORDER BY working_day DESC, hour_of_day;

-- export: top_hours
WITH hourly AS (
    SELECT working_day, hour_of_day, COUNT(*) AS observed_hours,
           AVG(1.0 * total_rides) AS mean_total,
           SUM(registered_rides) AS registered, SUM(total_rides) AS all_rides
    FROM bike_hour
    GROUP BY working_day, hour_of_day
), ranked AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY working_day
        ORDER BY mean_total DESC, hour_of_day) AS rank_in_day_type
    FROM hourly
)
SELECT CASE WHEN working_day = 1 THEN 'Working day' ELSE 'Non-working day' END AS day_type,
       rank_in_day_type, hour_of_day, observed_hours, ROUND(mean_total, 1) AS avg_trips,
       ROUND(100.0 * registered / NULLIF(all_rides, 0), 1) AS registered_share_pct
FROM ranked
WHERE rank_in_day_type <= 3
ORDER BY working_day DESC, rank_in_day_type;

-- export: weather_matched
-- Weight the clear-hour comparison by the sample count of wet hours in each
-- matched month × working-day × hour group. Code 2 (mist/clouds) is excluded.
-- Require at least 3 clear observations; do not treat unobserved hours as zero.
WITH strata AS (
    SELECT SUBSTR(service_date,1,7) AS year_month, working_day, hour_of_day,
           SUM(CASE WHEN weather_code = 1 THEN 1 ELSE 0 END) AS clear_n,
           SUM(CASE WHEN weather_code = 1 THEN total_rides ELSE 0 END) AS clear_trips,
           SUM(CASE WHEN weather_code >= 3 THEN 1 ELSE 0 END) AS wet_n,
           SUM(CASE WHEN weather_code >= 3 THEN total_rides ELSE 0 END) AS wet_trips
    FROM bike_hour GROUP BY SUBSTR(service_date,1,7), working_day, hour_of_day
), compared AS (
    SELECT working_day, SUM(wet_n) AS all_wet_hours,
           SUM(CASE WHEN clear_n >= 3 THEN wet_n ELSE 0 END) AS matched_wet_hours,
           SUM(CASE WHEN clear_n >= 3 THEN wet_trips ELSE 0 END) AS matched_wet_trips,
           SUM(CASE WHEN clear_n >= 3 THEN 1.0 * wet_n * clear_trips / clear_n ELSE 0 END) AS weighted_clear_trips
    FROM strata GROUP BY working_day
)
SELECT CASE WHEN working_day = 1 THEN 'Working day' ELSE 'Non-working day' END AS day_type,
       all_wet_hours, matched_wet_hours,
       ROUND(100.0 * matched_wet_hours / NULLIF(all_wet_hours,0), 1) AS match_coverage_pct,
       ROUND(1.0 * matched_wet_trips / NULLIF(matched_wet_hours,0), 1) AS wet_avg_trips,
       ROUND(weighted_clear_trips / NULLIF(matched_wet_hours,0), 1) AS matched_clear_avg_trips,
       ROUND(100.0 * (matched_wet_trips / NULLIF(weighted_clear_trips,0) - 1), 1) AS wet_difference_pct
FROM compared ORDER BY working_day DESC;

-- export: yearly_profile
SELECT SUBSTR(service_date,1,4) AS report_year,
       COUNT(*) AS observed_hours, SUM(total_rides) AS trips,
       ROUND(AVG(1.0 * total_rides), 1) AS avg_trips_per_hour
FROM bike_hour GROUP BY SUBSTR(service_date,1,4)
ORDER BY report_year;

-- MySQL 8.0+ | Dedicated schema; does not touch the existing retail project.
CREATE DATABASE IF NOT EXISTS bikeshare_portfolio;
USE bikeshare_portfolio;

CREATE TABLE IF NOT EXISTS bike_hour (
    fact_id INT PRIMARY KEY,
    service_date DATE NOT NULL,
    hour_of_day TINYINT UNSIGNED NOT NULL,
    working_day TINYINT UNSIGNED NOT NULL,
    weather_code TINYINT UNSIGNED NOT NULL,
    casual_rides SMALLINT UNSIGNED NOT NULL,
    registered_rides SMALLINT UNSIGNED NOT NULL,
    total_rides SMALLINT UNSIGNED NOT NULL,
    CONSTRAINT uq_bike_service_hour UNIQUE (service_date, hour_of_day),
    CONSTRAINT ck_bike_hour CHECK (hour_of_day BETWEEN 0 AND 23),
    CONSTRAINT ck_bike_working CHECK (working_day IN (0,1)),
    CONSTRAINT ck_bike_weather CHECK (weather_code BETWEEN 1 AND 4),
    CONSTRAINT ck_bike_reconciles CHECK (total_rides = casual_rides + registered_rides),
    INDEX ix_bike_window (working_day, hour_of_day)
);

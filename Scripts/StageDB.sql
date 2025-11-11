--=========================================================
--CREATE STAGE DATABASE
--=========================================================
USE MASTER;
GO

CREATE DATABASE FLIGHT_STAGE;
GO

USE FLIGHT_STAGE;
GO

-----------------------------------------------------------
--Create table for FLIGHT_AIRLINES source
-----------------------------------------------------------
CREATE TABLE Airlines_Stage (
    ID INT IDENTITY(1, 1) PRIMARY KEY,
    IATA_Code NVARCHAR(10),
    Airline NVARCHAR(255) NOT NULL
);
GO

-----------------------------------------------------------
--Create table for FLIGHT_FLIGHTS source
-----------------------------------------------------------
CREATE TABLE Flights_Stage (
    YEAR VARCHAR(255),
    MONTH VARCHAR(255),
    DAY VARCHAR(255),
    DAY_OF_WEEK VARCHAR(255),
    AIRLINE VARCHAR(255),
    FLIGHT_NUMBER VARCHAR(255),
    TAIL_NUMBER VARCHAR(255),
    ORIGIN_AIRPORT VARCHAR(255),
    DESTINATION_AIRPORT VARCHAR(255),
    SCHEDULED_DEPARTURE VARCHAR(255),
    DEPARTURE_TIME VARCHAR(255),
    DEPARTURE_DELAY VARCHAR(255),
    TAXI_OUT VARCHAR(255),
    WHEELS_OFF VARCHAR(255),
    SCHEDULED_TIME VARCHAR(255),
    ELAPSED_TIME VARCHAR(255),
    AIR_TIME VARCHAR(255),
    DISTANCE VARCHAR(255),
    WHEELS_ON VARCHAR(255),
    TAXI_IN VARCHAR(255),
    SCHEDULED_ARRIVAL VARCHAR(255),
    ARRIVAL_TIME VARCHAR(255),
    ARRIVAL_DELAY VARCHAR(255),
    DIVERTED VARCHAR(255),
    CANCELLED VARCHAR(255),
    CANCELLATION_REASON VARCHAR(255),
    AIR_SYSTEM_DELAY VARCHAR(255),
    SECURITY_DELAY VARCHAR(255),
    AIRLINE_DELAY VARCHAR(255),
    LATE_AIRCRAFT_DELAY VARCHAR(255),
    WEATHER_DELAY VARCHAR(255)
);
GO

USE MASTER;
GO

-----------------------------------------------------------
--Create table for FLIGHT_AIRLINES source
-----------------------------------------------------------
CREATE TABLE Airports_Stage (
    ID INT IDENTITY(1, 1) PRIMARY KEY,
    IATA_Code VARCHAR(50),
    Airport VARCHAR(500),
    City VARCHAR(255),
    State VARCHAR(255),
    Country VARCHAR(255),
    Latitude DECIMAL(9,6),
    Longitude DECIMAL(9,6),
    CreatedAt DATETIME,
    UpdatedAt DATETIME
);
GO

USE MASTER;
GO

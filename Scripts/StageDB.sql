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
    IATA_Code CHAR(2),
    Airline NVARCHAR(255) NOT NULL
);
GO

-----------------------------------------------------------
--Create table for FLIGHT_FLIGHTS source
-----------------------------------------------------------
CREATE TABLE Flights_Stage (
    ID BIGINT PRIMARY KEY,

    [YEAR] VARCHAR(10),
    [MONTH] VARCHAR(10),
    [DAY] VARCHAR(10),
    DAY_OF_WEEK VARCHAR(10),

    AIRLINE NVARCHAR(5),
    FLIGHT_NUMBER NVARCHAR(10),
    TAIL_NUMBER NVARCHAR(10),
    ORIGIN_AIRPORT NVARCHAR(5),
    DESTINATION_AIRPORT NVARCHAR(5),

    SCHEDULED_DEPARTURE VARCHAR(4),
    DEPARTURE_TIME VARCHAR(4),
    DEPARTURE_DELAY VARCHAR(10),
    TAXI_OUT VARCHAR(10),
    WHEELS_OFF VARCHAR(4),
    SCHEDULED_TIME VARCHAR(10),
    ELAPSED_TIME VARCHAR(10),
    AIR_TIME VARCHAR(10),
    DISTANCE VARCHAR(10),
    WHEELS_ON VARCHAR(4),
    TAXI_IN VARCHAR(10),
    SCHEDULED_ARRIVAL VARCHAR(4),
    ARRIVAL_TIME VARCHAR(4),
    ARRIVAL_DELAY VARCHAR(10),

    DIVERTED VARCHAR(1),
    CANCELLED VARCHAR(1),
    CANCELLATION_REASON VARCHAR(1),

    AIR_SYSTEM_DELAY VARCHAR(10),
    SECURITY_DELAY VARCHAR(10),
    AIRLINE_DELAY VARCHAR(10),
    LATE_AIRCRAFT_DELAY VARCHAR(10),
    WEATHER_DELAY VARCHAR(10),

    created_at VARCHAR(30),
    modified_at VARCHAR(30)
)
GO

-----------------------------------------------------------
--Create table for FLIGHT_AIRLINES source
-----------------------------------------------------------
CREATE TABLE Airports_Stage (
    ID INT IDENTITY(1, 1) PRIMARY KEY,
    IATA_Code VARCHAR(50),
    Airport NVARCHAR(500),
    City NVARCHAR(255),
    State VARCHAR(255),
    Country NVARCHAR(255),
    Latitude DECIMAL(9,6),
    Longitude DECIMAL(9,6),
    CreatedAt DATETIME,
    UpdatedAt DATETIME
);
GO

USE MASTER;
GO
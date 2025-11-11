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

    [YEAR] NVARCHAR(10),
    [MONTH] NVARCHAR(10),
    [DAY] NVARCHAR(10),
    DAY_OF_WEEK NVARCHAR(10),

    AIRLINE NVARCHAR(2),
    FLIGHT_NUMBER NVARCHAR(10),
    TAIL_NUMBER NVARCHAR(10),
    ORIGIN_AIRPORT NVARCHAR(5),
    DESTINATION_AIRPORT NVARCHAR(5),

    SCHEDULED_DEPARTURE NVARCHAR(4),
    DEPARTURE_TIME NVARCHAR(4),
    DEPARTURE_DELAY NVARCHAR(10),
    TAXI_OUT NVARCHAR(10),
    WHEELS_OFF NVARCHAR(4),
    SCHEDULED_TIME NVARCHAR(10),
    ELAPSED_TIME NVARCHAR(10),
    AIR_TIME NVARCHAR(10),
    DISTANCE NVARCHAR(10),
    WHEELS_ON NVARCHAR(4),
    TAXI_IN NVARCHAR(10),
    SCHEDULED_ARRIVAL NVARCHAR(4),
    ARRIVAL_TIME NVARCHAR(4),
    ARRIVAL_DELAY NVARCHAR(10),
    DIVERTED NVARCHAR(1),
    CANCELLED NVARCHAR(1),
    CANCELLATION_REASON NVARCHAR(1),
    AIR_SYSTEM_DELAY NVARCHAR(10),
    SECURITY_DELAY NVARCHAR(10),
    AIRLINE_DELAY NVARCHAR(10),
    LATE_AIRCRAFT_DELAY NVARCHAR(10),
    WEATHER_DELAY NVARCHAR(10),
    created_at NVARCHAR(30),
    modified_at NVARCHAR(30)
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

--=========================================================
--CREATE AIRPORTS DATABASE
--=========================================================
USE MASTER;
GO

CREATE DATABASE FLIGHT_AIRPORTS;
GO

USE FLIGHT_AIRPORTS;
GO

CREATE TABLE Airports_Source (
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


USE MASTER;
GO

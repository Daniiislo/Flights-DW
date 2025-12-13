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
    IATA_Code VARCHAR(10) PRIMARY KEY,
    Airport NVARCHAR(500),
    City NVARCHAR(255),
    [State] VARCHAR(10),
    Country NVARCHAR(255),
    Latitude DECIMAL(9,6),
    Longitude DECIMAL(9,6),
    CreatedAt DATETIME,
    UpdatedAt DATETIME
);



USE MASTER;
GO

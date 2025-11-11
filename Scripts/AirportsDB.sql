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
    IATA_Code CHAR(3),
    Airport NVARCHAR(500),
    City NVARCHAR(255),
    [State] CHAR(2),
    Country NVARCHAR(255),
    Latitude DECIMAL(9,6),
    Longitude DECIMAL(9,6),
    CreatedAt DATETIME,
    UpdatedAt DATETIME
);



USE MASTER;
GO

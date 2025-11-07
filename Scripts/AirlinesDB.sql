--=========================================================
--CREATE AIRLINES DATABASE
--=========================================================
USE MASTER;
GO

CREATE DATABASE FLIGHT_AIRLINES;
GO

USE FLIGHT_AIRLINES;
GO

CREATE TABLE Airlines_Source (
    IATA_Code NVARCHAR(10) PRIMARY KEY,
    Airline NVARCHAR(255) NOT NULL,
    CreatedAt DATETIME,
    UpdatedAt DATETIME
);
GO

USE MASTER;
GO
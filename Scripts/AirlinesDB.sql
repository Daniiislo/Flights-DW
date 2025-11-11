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
    ID INT IDENTITY(1, 1) PRIMARY KEY,
    IATA_Code CHAR(2),
    Airline NVARCHAR(255) NOT NULL,
    CreatedAt DATETIME,
    UpdatedAt DATETIME
);
GO

USE MASTER;
GO
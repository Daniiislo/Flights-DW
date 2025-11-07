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

USE MASTER;
GO
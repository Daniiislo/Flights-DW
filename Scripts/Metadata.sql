--=========================================================
--CREATE METADATA DATABASE
--=========================================================
USE MASTER;
GO
CREATE DATABASE FLIGHT_METADATA;
GO

USE FLIGHT_METADATA;
GO

CREATE TABLE DataFlow (
    ID INT NOT NULL IDENTITY(1,1) PRIMARY KEY,
    SRC_NAME VARCHAR(255) NOT NULL,
    LSET DATETIME,
    CET DATETIME
);

INSERT INTO DataFlow (SRC_NAME, LSET, CET) VALUES
('airlines', '2000-01-01 00:00:00', '2000-01-01 00:00:00'),
('airports', '2000-01-01 00:00:00', '2000-01-01 00:00:00'),
('flights', '2000-01-01 00:00:00', '2000-01-01 00:00:00');

USE MASTER
GO
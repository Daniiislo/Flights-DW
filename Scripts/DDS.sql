----------------------------
-- Dimensional Data Store --
----------------------------
USE master;
GO

IF DB_ID('FLIGHT_DDS') IS NULL
    CREATE DATABASE FLIGHT_DDS;
GO

USE FLIGHT_DDS;
GO

--------------
-- Dim_Date --
--------------
IF OBJECT_ID('Dim_Date') IS NULL
CREATE TABLE Dim_Date (
    DateKey        INT IDENTITY(1,1) PRIMARY KEY,
    [Date]         DATE,
    [Year]         INT,
    [Quarter]      INT,
    [Month]        INT,
    MonthName      VARCHAR(9),
    [Day]          INT, 
    DayOfWeek      INT,
    DayName        VARCHAR(9),
    IsWeekend      BIT,
    Season         VARCHAR(6)
);
GO

-----------------
-- Dim_Airline --
-----------------
IF OBJECT_ID('Dim_Airline') IS NULL
CREATE TABLE Dim_Airline (
    AirlineKey     INT IDENTITY(1,1) PRIMARY KEY,
    AirlineCode    CHAR(2) NOT NULL UNIQUE, -- IATA_CODE
    AirlineName    NVARCHAR(200) NULL
);
GO

-----------------
-- Dim_Airport --
-----------------
IF OBJECT_ID('Dim_Airport') IS NULL
CREATE TABLE Dim_Airport (
    AirportKey     INT IDENTITY(1,1) PRIMARY KEY,
    AirportCode    CHAR(3) NOT NULL UNIQUE, -- IATA_CODE
    AirportName    NVARCHAR(200) NULL,
    City           NVARCHAR(100) NULL,
    [State]        CHAR(2) NULL,
    Country        NVARCHAR(10) NULL DEFAULT 'USA',
    Latitude       INT NULL,
    Longitude      INT NULL
);
GO

--------------------
-- Dim_TimeBucket --
--------------------
IF OBJECT_ID('Dim_TimeBucket') IS NULL
CREATE TABLE Dim_TimeBucket (
    TimeBucketKey  INT IDENTITY(1,1) PRIMARY KEY,
    HourOfDay      INT NOT NULL,           -- [0;23]
    Bucket         CHAR(5) NOT NULL,       -- '00-05' -> '06-09' -> '10–13' -> '14–17' -> '18–21' -> '22–23'
    [Type]         VARCHAR(30) NOT NULL    -- 'late night' -> 'morning peak' -> 'late morning' -> 'afternoon peak' -> 'evening' -> 'night'
);
GO

-- Constraint: each Bucket must correspond to its correct Type
ALTER TABLE Dim_TimeBucket
ADD CONSTRAINT CK_DimTimeBucket_Bucket_Type
CHECK (
    (Bucket = '00-05' AND [Type] = 'late night') OR
    (Bucket = '06-09' AND [Type] = 'morning peak') OR
    (Bucket = '10-13' AND [Type] = 'late morning') OR
    (Bucket = '14-17' AND [Type] = 'afternoon peak') OR
    (Bucket = '18-21' AND [Type] = 'evening') OR
    (Bucket = '22-23' AND [Type] = 'night')
);
GO

-----------------
-- Fact_Flight --
-----------------
IF OBJECT_ID('Fact_Flight') IS NULL
CREATE TABLE Fact_Flight (
    FlightKey              BIGINT IDENTITY(1,1) PRIMARY KEY,

    -- Foreign Keys
    DateKey                INT NOT NULL REFERENCES Dim_Date(DateKey),
    AirlineKey             INT NOT NULL REFERENCES Dim_Airline(AirlineKey),
    OriginAirportKey       INT NOT NULL REFERENCES Dim_Airport(AirportKey),
    DestinationAirportKey  INT NOT NULL REFERENCES Dim_Airport(AirportKey),
    TimeBucketKey          INT NOT NULL REFERENCES Dim_TimeBucket(TimeBucketKey),

    -- Degenerate attributes
    FlightNumber           NVARCHAR(10) NULL,
    TailNumber             NVARCHAR(10) NULL,

    -- Distance
    Distance               INT NULL,

    -- Duration (minutes)
    ScheduledTime          INT NULL,   -- from SCHEDULED_TIME
    ElapsedTime            INT NULL,   -- from ELAPSED_TIME (actual gate-to-gate)
    TaxiOut                INT NULL,
    TaxiIn                 INT NULL,
    AirTime                INT NULL,

    -- Delays (minutes)
    DepartureDelay         INT NULL,
    ArrivalDelay           INT NULL,

    -- Delay causes (minutes)
    AirlineDelay           INT NULL,
    WeatherDelay           INT NULL,
    AirSystemDelay         INT NULL,
    SecurityDelay          INT NULL,
    LateAircraftDelay      INT NULL,

    -- Total delay (computed)
    TotalDelay AS (
        ISNULL(AirlineDelay,0) +
        ISNULL(WeatherDelay,0) +
        ISNULL(AirSystemDelay,0) +
        ISNULL(SecurityDelay,0) +
        ISNULL(LateAircraftDelay,0)
    ) PERSISTED,

    -- Single status set by ETL: 'OTP' | 'Delayed' | 'Cancelled' | 'Diverted'
    Status VARCHAR(10) NOT NULL,

    -- Cancellation reason (only meaningful when Status='Cancelled')
    CancellationReason CHAR(1) NULL  -- A/B/C
);
GO

-- 1) Restrict allowed Status values
ALTER TABLE Fact_Flight
ADD CONSTRAINT CK_FactFlight_Status_Enum
CHECK (Status IN ('OTP','Delayed','Cancelled','Diverted'));

-- 2) Cancellation reason only when Cancelled; otherwise must be NULL
ALTER TABLE Fact_Flight
ADD CONSTRAINT CK_FactFlight_CancelReason_OnlyWhenCancelled
CHECK (
    (Status = 'Cancelled' AND CancellationReason IN ('A','B','C')) OR
    (Status <> 'Cancelled' AND CancellationReason IS NULL)
);

-- 3) ArrivalDelay must align with Status semantic (OTP <= 15, Delayed > 15)
--    Cancelled/Diverted must not carry ArrivalDelay
ALTER TABLE Fact_Flight
ADD CONSTRAINT CK_FactFlight_ArrivalDelay_ByStatus
CHECK (
    (Status = 'OTP'      AND ArrivalDelay IS NOT NULL AND ArrivalDelay <= 15)
 OR (Status = 'Delayed'  AND ArrivalDelay IS NOT NULL AND ArrivalDelay > 15)
 OR (Status IN ('Cancelled','Diverted') AND ArrivalDelay IS NULL)
);

-- 4) ElapsedTime composition:
--    For OTP/Delayed: require all three components present and ElapsedTime = TaxiOut + AirTime + TaxiIn
--    For Cancelled/Diverted: force all to NULL (no actual gate-to-gate timing)
ALTER TABLE Fact_Flight
ADD CONSTRAINT CK_FactFlight_Elapsed_Composition
CHECK (
    (Status IN ('OTP','Delayed')
        AND ElapsedTime IS NOT NULL
        AND TaxiOut   IS NOT NULL
        AND AirTime   IS NOT NULL
        AND TaxiIn    IS NOT NULL
        AND ElapsedTime = TaxiOut + AirTime + TaxiIn
    )
 OR (Status IN ('Cancelled','Diverted')
        AND ElapsedTime IS NULL
        AND TaxiOut   IS NULL
        AND AirTime   IS NULL
        AND TaxiIn    IS NULL
    )
);
GO
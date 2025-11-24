----------------------------
-- Dimensional Data Store --
----------------------------
USE MASTER;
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

-- Insert data into Dim_Date from 2015-01-01 to 2015-12-30
DECLARE @StartDate DATE = '2015-01-01';
DECLARE @EndDate DATE = '2015-12-31';
DECLARE @CurrentDate DATE = @StartDate;

WHILE @CurrentDate <= @EndDate
BEGIN
    INSERT INTO Dim_Date (
        [Date],
        [Year],
        [Quarter],
        [Month],
        MonthName,
        [Day],
        DayOfWeek,
        DayName,
        IsWeekend,
        Season
    )
    VALUES (
        @CurrentDate,
        YEAR(@CurrentDate),
        DATEPART(QUARTER, @CurrentDate),
        MONTH(@CurrentDate),
        DATENAME(MONTH, @CurrentDate),
        DAY(@CurrentDate),
        DATEPART(WEEKDAY, @CurrentDate),
        DATENAME(WEEKDAY, @CurrentDate),
        CASE WHEN DATEPART(WEEKDAY, @CurrentDate) IN (1, 7) THEN 1 ELSE 0 END, -- 1=Sunday, 7=Saturday, 2=Monday
        CASE 
            WHEN MONTH(@CurrentDate) IN (3, 4, 5) THEN 'Spring'
            WHEN MONTH(@CurrentDate) IN (6, 7, 8) THEN 'Summer'
            WHEN MONTH(@CurrentDate) IN (9, 10, 11) THEN 'Fall'
            ELSE 'Winter'
        END
    );
    
    SET @CurrentDate = DATEADD(DAY, 1, @CurrentDate);
END;
GO

-----------------
-- Dim_Airlines --
-----------------
IF OBJECT_ID('Dim_Airlines') IS NULL
CREATE TABLE Dim_Airlines (
    AirlineKey     INT IDENTITY(1,1) PRIMARY KEY,
    AirlineCode    CHAR(2) NOT NULL, -- IATA_CODE
    AirlineSK_NDS   INT UNIQUE,
    AirlineName    NVARCHAR(255) NULL,
    SourceID       INT NULL,
    Status         INT NULL, -- 1=Active, 0=Inactive
    CreatedAt      DATETIME DEFAULT GETDATE(),
    UpdatedAt      DATETIME NULL,

    CONSTRAINT CK_DimAirlines_Status_Enum CHECK (Status IN (0,1)),
);
GO

-----------------
-- Dim_Airports --
-----------------
IF OBJECT_ID('Dim_Airports') IS NULL
CREATE TABLE Dim_Airports (
    AirportKey     INT IDENTITY(1,1) PRIMARY KEY,
    AirportCode    CHAR(3) NOT NULL, -- IATA_CODE
    AirportSK_NDS  INT UNIQUE,
    AirportName    NVARCHAR(200) NULL,
    City           NVARCHAR(100) NULL,
    [State]        CHAR(2) NULL,
    Country        NVARCHAR(50) NULL DEFAULT 'USA',
    Latitude       INT NULL,
    Longitude      INT NULL,
    SourceID       INT NULL,
    Status         INT NULL, -- 1=Active, 0=Inactive
    CreatedAt      DATETIME DEFAULT GETDATE(),
    UpdatedAt      DATETIME NULL,

    CONSTRAINT CK_DimAirports_Status_Enum CHECK (Status IN (0,1)),
);
GO

--------------------
-- Dim_TimeBuckets --
--------------------
IF OBJECT_ID('Dim_TimeBuckets') IS NULL
CREATE TABLE Dim_TimeBuckets (
    TimeBucketKey  INT IDENTITY(1,1) PRIMARY KEY,
    HourOfDay      INT NOT NULL,           -- [0;23]
    Bucket         CHAR(5) NOT NULL,       -- '00-05' -> '06-09' -> '10-13' -> '14-17' -> '18-21' -> '22-23'
    [Type]         VARCHAR(30) NOT NULL    -- 'late night' -> 'morning peak' -> 'late morning' -> 'afternoon peak' -> 'evening' -> 'night'
);
GO

-- Constraint: each Bucket must correspond to its correct Type
ALTER TABLE Dim_TimeBuckets
ADD CONSTRAINT CK_DimTimeBucket_Bucket_Type
CHECK (
    (Bucket = '00-05' AND [Type] = 'late night') OR
    (Bucket = '06-09' AND [Type] = 'morning peak') OR
    (Bucket = '10-13' AND [Type] = 'late morning') OR
    (Bucket = '14-17' AND [Type] = 'afternoon peak') OR
    (Bucket = '18-21' AND [Type] = 'evening') OR
    (Bucket = '22-23' AND [Type] = 'night')
);

-- Constraint: each HourOfDay must be unique (0-23)
ALTER TABLE Dim_TimeBuckets
ADD CONSTRAINT UQ_DimTimeBucket_HourOfDay UNIQUE (HourOfDay);
GO

-- Insert data into Dim_TimeBuckets for all 24 hours (0-23)
INSERT INTO Dim_TimeBuckets (HourOfDay, Bucket, [Type])
VALUES
    -- Late night: 00-05
    (0, '00-05', 'late night'),
    (1, '00-05', 'late night'),
    (2, '00-05', 'late night'),
    (3, '00-05', 'late night'),
    (4, '00-05', 'late night'),
    (5, '00-05', 'late night'),
    -- Morning peak: 06-09
    (6, '06-09', 'morning peak'),
    (7, '06-09', 'morning peak'),
    (8, '06-09', 'morning peak'),
    (9, '06-09', 'morning peak'),
    -- Late morning: 10-13
    (10, '10-13', 'late morning'),
    (11, '10-13', 'late morning'),
    (12, '10-13', 'late morning'),
    (13, '10-13', 'late morning'),
    -- Afternoon peak: 14-17
    (14, '14-17', 'afternoon peak'),
    (15, '14-17', 'afternoon peak'),
    (16, '14-17', 'afternoon peak'),
    (17, '14-17', 'afternoon peak'),
    -- Evening: 18-21
    (18, '18-21', 'evening'),
    (19, '18-21', 'evening'),
    (20, '18-21', 'evening'),
    (21, '18-21', 'evening'),
    -- Night: 22-23
    (22, '22-23', 'night'),
    (23, '22-23', 'night');
GO

-----------------
-- Fact_Flights --
-----------------
IF OBJECT_ID('Fact_Flights') IS NULL
CREATE TABLE Fact_Flights (
    FlightKey              BIGINT IDENTITY(1,1) PRIMARY KEY,

    -- Foreign Keys
    DateKey                INT NOT NULL REFERENCES Dim_Date(DateKey),
    AirlineKey             INT NOT NULL REFERENCES Dim_Airlines(AirlineKey),
    OriginAirportKey       INT NOT NULL REFERENCES Dim_Airports(AirportKey),
    DestinationAirportKey  INT NOT NULL REFERENCES Dim_Airports(AirportKey),
    TimeBucketKey          INT NOT NULL REFERENCES Dim_TimeBuckets(TimeBucketKey),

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
ALTER TABLE Fact_Flights
ADD CONSTRAINT CK_FactFlight_Status_Enum
CHECK (Status IN ('OTP','Delayed','Cancelled','Diverted'));

-- 2) Cancellation reason only when Cancelled; otherwise must be NULL
ALTER TABLE Fact_Flights
ADD CONSTRAINT CK_FactFlight_CancelReason_OnlyWhenCancelled
CHECK (
    (Status = 'Cancelled' AND CancellationReason IN ('A','B','C')) OR
    (Status <> 'Cancelled' AND CancellationReason IS NULL)
);

-- 3) ArrivalDelay must align with Status semantic (OTP <= 15, Delayed > 15)
--    Cancelled/Diverted must not carry ArrivalDelay
ALTER TABLE Fact_Flights
ADD CONSTRAINT CK_FactFlight_ArrivalDelay_ByStatus
CHECK (
    (Status = 'OTP'      AND ArrivalDelay IS NOT NULL AND ArrivalDelay <= 15)
 OR (Status = 'Delayed'  AND ArrivalDelay IS NOT NULL AND ArrivalDelay > 15)
 OR (Status IN ('Cancelled','Diverted') AND ArrivalDelay IS NULL)
);

-- 4) ElapsedTime composition:
--    For OTP/Delayed: require all three components present and ElapsedTime = TaxiOut + AirTime + TaxiIn
--    For Cancelled/Diverted: force all to NULL (no actual gate-to-gate timing)
ALTER TABLE Fact_Flights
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

USE MASTER;
GO

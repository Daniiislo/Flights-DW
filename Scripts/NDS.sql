---------------------------
-- Nomarlized Data Store --
---------------------------
USE MASTER;
GO

IF DB_ID('FLIGHT_NDS') IS NULL
    CREATE DATABASE FLIGHT_NDS;
GO

USE FLIGHT_NDS;
GO

-------------------
-- Source System --
-------------------
IF OBJECT_ID('dbo.SourceSystem') IS NULL
CREATE TABLE dbo.SourceSystem (
    SourceID        INT IDENTITY(1,1) PRIMARY KEY,
    SourceName      VARCHAR(100) NOT NULL UNIQUE,
    [Description]   NVARCHAR(255),
);
GO

INSERT INTO SourceSystem (SourceName, Description) VALUES
('SourceA', 'Nguồn dữ liệu 1')

-----------------
-- Airline_NDS --
-----------------
IF OBJECT_ID('dbo.Airlines_NDS') IS NULL
CREATE TABLE dbo.Airlines_NDS (
    AirlineSK     INT IDENTITY(1,1) PRIMARY KEY,   -- Surrogate Key at NDS
    AirlineCode   CHAR(2)       NOT NULL,          -- Natural Key (IATA)
    AirlineName   NVARCHAR(255) NULL,
    SourceID      INT           NOT NULL,
    CreatedAt     DATETIME NULL,
    UpdatedAt     DATETIME NULL

    CONSTRAINT UQ_Airline_NDS_NK UNIQUE (AirlineCode, SourceID),
    CONSTRAINT FK_Airline_NDS_Source FOREIGN KEY (SourceID) REFERENCES dbo.SourceSystem(SourceID)
);
GO

-----------------
-- Airport_NDS --
-----------------
IF OBJECT_ID('dbo.Airports_NDS') IS NULL
CREATE TABLE dbo.Airports_NDS (
    AirportSK      INT IDENTITY(1,1) PRIMARY KEY,  -- Surrogate Key at NDS
    AirportCode    CHAR(3)       NOT NULL,         -- Natural Key (IATA)
    AirportName    NVARCHAR(200) NULL,
    City           NVARCHAR(100) NULL,
    [State]        CHAR(2)       NULL,                
    Country        NVARCHAR(50)  NULL,
    Latitude       INT           NULL,
    Longitude      INT           NULL,
    SourceID       INT           NOT NULL,
    CreatedAt      DATETIME NULL,
    UpdatedAt      DATETIME NULL

    CONSTRAINT UQ_Airport_NDS_NK UNIQUE (AirportCode, SourceID),
    CONSTRAINT FK_Airport_NDS_Source FOREIGN KEY (SourceID) REFERENCES dbo.SourceSystem(SourceID)
);
GO

----------------
-- Flight_NDS --
----------------
IF OBJECT_ID('dbo.Flights_NDS') IS NULL
CREATE TABLE dbo.Flights_NDS (
    FlightSK              BIGINT IDENTITY(1,1) PRIMARY KEY, -- Surrogate Key at NDS
    FlightNK              BIGINT NOT NULL,                  -- Natural key from Stage  

    -- Foreign Keys to NDS dimensions
    AirlineSK            INT NOT NULL,   -- FK -> Airline_NDS(AirlineSK)
    OriginAirportSK      INT NOT NULL,   -- FK -> Airport_NDS(AirportSK)
    DestinationAirportSK INT NOT NULL,   -- FK -> Airport_NDS(AirportSK)

    -- Business attributes
    [Year]                INT NOT NULL,
    [Month]               INT NOT NULL,
    [Day]                 INT NOT NULL,
    [DayOfWeek]           INT NULL,
    FlightNumber          NVARCHAR(10) NOT NULL,
    TailNumber            NVARCHAR(10) NULL,
    ScheduledDeparture    VARCHAR(4) NULL,    -- HHMM

    -- Raw schedule/actual (as provided)
    DepartureTime         VARCHAR(4) NULL,    -- HHMM
    DepartureDelay        INT NULL,    -- minutes
    TaxiOut               INT NULL,
    WheelsOff             VARCHAR(4) NULL,    -- HHMM
    ScheduledTime         INT NULL,    -- minutes
    ElapsedTime           INT NULL,    -- minutes
    AirTime               INT NULL,    -- minutes
    Distance              INT NULL,
    WheelsOn              VARCHAR(4) NULL,    -- HHMM
    TaxiIn                INT NULL,
    ScheduledArrival      VARCHAR(4) NULL,    -- HHMM
    ArrivalTime           VARCHAR(4) NULL,    -- HHMM
    ArrivalDelay          INT NULL,    -- minutes

    -- Single status set by ETL: 'OTP' | 'Delayed' | 'Cancelled' | 'Diverted'
    Status VARCHAR(10) NOT NULL,

    CancellationReason    CHAR(1) NULL,   -- A/B/C

    -- Delay causes (raw minutes)
    AirSystemDelay        INT NULL,
    SecurityDelay         INT NULL,
    AirlineDelay          INT NULL,
    LateAircraftDelay     INT NULL,
    WeatherDelay          INT NULL,

    -- Raw metadata from stage
    SourceID              INT       NOT NULL,
    CreatedAt             DATETIME  NULL,
    UpdatedAt             DATETIME  NULL,

    -- Foreign Keys
    CONSTRAINT FK_Flight_NDS_Airline FOREIGN KEY (AirlineSK) REFERENCES dbo.Airlines_NDS (AirlineSK),
    CONSTRAINT FK_Flight_NDS_OriginAirport FOREIGN KEY (OriginAirportSK) REFERENCES dbo.Airports_NDS (AirportSK),
    CONSTRAINT FK_Flight_NDS_DestinationAirport FOREIGN KEY (DestinationAirportSK) REFERENCES dbo.Airports_NDS (AirportSK),
    CONSTRAINT FK_Flight_NDS_Source FOREIGN KEY (SourceID) REFERENCES dbo.SourceSystem(SourceID),

    -- Natural key uniqueness (single-column)
    CONSTRAINT UQ_Flight_NDS_FlightNK UNIQUE (FlightNK, SourceID)
);

-- 1) Validate DayOfWeek is 1-7
ALTER TABLE Flights_NDS
ADD CONSTRAINT CK_Flights_NDS_DayOfWeek
CHECK (DayOfWeek BETWEEN 1 AND 7);

-- 2) Restrict allowed Status values
ALTER TABLE Flights_NDS
ADD CONSTRAINT CK_Flights_NDS_Status_Enum
CHECK (Status IN ('OTP','Delayed','Cancelled','Diverted'));

-- 3) Cancellation reason only when Cancelled; otherwise must be NULL
ALTER TABLE Flights_NDS
ADD CONSTRAINT CK_Flights_NDS_CancelReason_OnlyWhenCancelled
CHECK (
    (Status = 'Cancelled' AND CancellationReason IN ('A','B','C')) OR
    (Status <> 'Cancelled' AND CancellationReason IS NULL)
);

-- 4) ArrivalDelay must align with Status semantic (OTP <= 15, Delayed > 15)
--    Cancelled/Diverted must not carry ArrivalDelay
ALTER TABLE Flights_NDS
ADD CONSTRAINT CK_Flights_NDS_ArrivalDelay_ByStatus
CHECK (
    (Status = 'OTP'      AND ArrivalDelay IS NOT NULL AND ArrivalDelay <= 15)
 OR (Status = 'Delayed'  AND ArrivalDelay IS NOT NULL AND ArrivalDelay > 15)
 OR (Status IN ('Cancelled','Diverted') AND ArrivalDelay IS NULL)
);

-- 5) ElapsedTime composition:
--    For OTP/Delayed: require all three components present and ElapsedTime = TaxiOut + AirTime + TaxiIn
--    For Cancelled/Diverted: force all to NULL (no actual gate-to-gate timing)
ALTER TABLE Flights_NDS
ADD CONSTRAINT CK_Flights_NDS_Elapsed_Composition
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

-- 6) ScheduledDeparture and ScheduledArrival must always be present 
ALTER TABLE Flights_NDS
ADD CONSTRAINT CK_Flights_NDS_Scheduled_AlwaysPresent
CHECK (
    ScheduledDeparture IS NOT NULL
    AND ScheduledArrival IS NOT NULL
);

-- 7) For Cancelled/Diverted flights, all key actual times must be NULL;
--    For OTP/Delayed, actual times must NOT be NULL
ALTER TABLE Flights_NDS
ADD CONSTRAINT CK_Flights_NDS_Times_WhenCancelled
CHECK (
    (Status IN ('Cancelled','Diverted') AND
        DepartureTime IS NULL AND
        WheelsOff    IS NULL AND
        WheelsOn     IS NULL AND
        ArrivalTime  IS NULL
    )
 OR
    (Status IN ('OTP','Delayed') AND
        DepartureTime IS NOT NULL AND
        WheelsOff    IS NOT NULL AND
        WheelsOn     IS NOT NULL AND
        ArrivalTime  IS NOT NULL
    )
);

GO

USE MASTER;
GO
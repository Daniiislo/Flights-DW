---------------------------
-- Nomarlized Data Store --
---------------------------
USE master;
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
    [Description]   NVARCHAR(255)
);
GO

-----------------
-- Airline_NDS --
-----------------
IF OBJECT_ID('dbo.Airline_NDS') IS NULL
CREATE TABLE dbo.Airline_NDS (
    AirlineKey    BIGINT IDENTITY(1,1) PRIMARY KEY,   -- Surrogate Key at NDS
    AirlineCode   CHAR(2)       NOT NULL,             -- Natural Key (IATA)
    AirlineName   NVARCHAR(200) NULL,
    SourceID      INT           NOT NULL,
    CONSTRAINT UQ_Airline_NDS_NK UNIQUE (AirlineCode),
    CONSTRAINT FK_Airline_NDS_Source FOREIGN KEY (SourceID) REFERENCES dbo.SourceSystem(SourceID)
);
GO

-----------------
-- Airport_NDS --
-----------------
IF OBJECT_ID('dbo.Airport_NDS') IS NULL
CREATE TABLE dbo.Airport_NDS (
    AirportKey     BIGINT IDENTITY(1,1) PRIMARY KEY,  -- Surrogate Key at NDS
    AirportCode    CHAR(3)       NOT NULL,            -- Natural Key (IATA)
    AirportName    NVARCHAR(200) NULL,
    City           NVARCHAR(100) NULL,
    [State]        CHAR(2) NULL,                
    Country        NVARCHAR(50)  NULL,
    Latitude       DECIMAL(10,6) NULL,
    Longitude      DECIMAL(10,6) NULL,
    SourceID       INT           NOT NULL,
    CONSTRAINT UQ_Airport_NDS_NK UNIQUE (AirportCode),
    CONSTRAINT FK_Airport_NDS_Source FOREIGN KEY (SourceID) REFERENCES dbo.SourceSystem(SourceID)
);
GO

----------------
-- Flight_NDS --
----------------
IF OBJECT_ID('dbo.Flight_NDS') IS NULL
CREATE TABLE dbo.Flight_NDS (
    FlightKey             BIGINT IDENTITY(1,1) PRIMARY KEY, -- Surrogate Key at NDS
    FlightNK              BIGINT NOT NULL,                  -- Natural key from Stage  

    -- Foreign Keys to NDS dimensions
    AirlineKey            BIGINT NOT NULL,   -- FK -> Airline_NDS(AirlineKey)
    OriginAirportKey      BIGINT NOT NULL,   -- FK -> Airport_NDS(AirportKey)
    DestinationAirportKey BIGINT NOT NULL,   -- FK -> Airport_NDS(AirportKey)

    -- Business attributes
    [Year]                INT NOT NULL,
    [Month]               INT NOT NULL,
    [Day]                 INT NOT NULL,
    [DayOfWeek]           INT NULL,
    FlightNumber          NVARCHAR(10) NOT NULL,
    TailNumber            NVARCHAR(10) NULL,
    ScheduledDeparture    INT NULL,    -- HHMM

    -- Raw schedule/actual (as provided)
    DepartureTime         INT NULL,    -- HHMM
    DepartureDelay        INT NULL,    -- minutes
    TaxiOut               INT NULL,
    WheelsOff             INT NULL,    -- HHMM
    ScheduledTime         INT NULL,    -- minutes
    ElapsedTime           INT NULL,    -- minutes
    AirTime               INT NULL,    -- minutes
    Distance              INT NULL,
    WheelsOn              INT NULL,    -- HHMM
    TaxiIn                INT NULL,
    ScheduledArrival      INT NULL,    -- HHMM
    ArrivalTime           INT NULL,    -- HHMM
    ArrivalDelay          INT NULL,    -- minutes

    -- Status & reason (raw)
    Diverted              BIT NULL,
    Cancelled             BIT NULL,
    CancellationReason    CHAR(1) NULL,   -- A/B/C

    -- Delay causes (raw minutes)
    AirSystemDelay        INT NULL,
    SecurityDelay         INT NULL,
    AirlineDelay          INT NULL,
    LateAircraftDelay     INT NULL,
    WeatherDelay          INT NULL,

    -- Raw metadata from stage
    CreatedAt             DATETIME2 NULL,
    ModifiedAt            DATETIME2 NULL,

    -- Data quality checks
    CONSTRAINT CK_Flight_NDS_CancelReason CHECK (CancellationReason IS NULL OR CancellationReason IN ('A','B','C')),

    -- Foreign Keys
    CONSTRAINT FK_FlightNDS_Airline FOREIGN KEY (AirlineKey) REFERENCES dbo.Airline_NDS (AirlineKey),
    CONSTRAINT FK_FlightNDS_OriginAirport FOREIGN KEY (OriginAirportKey) REFERENCES dbo.Airport_NDS (AirportKey),
    CONSTRAINT FK_FlightNDS_DestinationAirport FOREIGN KEY (DestinationAirportKey) REFERENCES dbo.Airport_NDS (AirportKey),

    -- Natural key uniqueness (single-column)
    CONSTRAINT UQ_Flight_NDS_FlightNK UNIQUE (FlightNK)
);
GO
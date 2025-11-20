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
    SourceID              INT       NOT NULL,
    CreatedAt             DATETIME  NULL,
    UpdatedAt             DATETIME  NULL,

    -- Data quality checks
    CONSTRAINT CK_Flight_NDS_CancelReason CHECK (
        (Cancelled = 1 AND CancellationReason IN ('A','B','C')) OR
        (Cancelled = 0 AND CancellationReason IS NULL)
    ),

    -- Foreign Keys
    CONSTRAINT FK_Flight_NDS_Airline FOREIGN KEY (AirlineSK) REFERENCES dbo.Airlines_NDS (AirlineSK),
    CONSTRAINT FK_Flight_NDS_OriginAirport FOREIGN KEY (OriginAirportSK) REFERENCES dbo.Airports_NDS (AirportSK),
    CONSTRAINT FK_Flight_NDS_DestinationAirport FOREIGN KEY (DestinationAirportSK) REFERENCES dbo.Airports_NDS (AirportSK),
    CONSTRAINT FK_Flight_NDS_Source FOREIGN KEY (SourceID) REFERENCES dbo.SourceSystem(SourceID),

    -- Natural key uniqueness (single-column)
    CONSTRAINT UQ_Flight_NDS_FlightNK UNIQUE (FlightNK, SourceID)
);
GO

USE MASTER;
GO
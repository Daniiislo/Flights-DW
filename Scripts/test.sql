use FLIGHT_METADATA
go

update DataFlow
set CET = '2000-01-01 00:00:00', LSET = '2000-01-01 00:00:00'

select * from DataFlow

update DL_NDS
set CET = '2000-01-01 00:00:00', LSET = '2000-01-01 00:00:00'

select * from DL_NDS

------------------------------------------------------
use FLIGHT_STAGE
go

select * from Airlines_Stage
select * from Airports_Stage
select * from Flights_Stage
select count(*) from Flights_Stage where len(ORIGIN_AIRPORT) != 3

truncate table flights_stage

-------------------------------------------------------
use FLIGHT_AIRLINES
GO

SELECT * from Airlines_Source

truncate table airlines_source

-------------------------------------------------------
use FLIGHT_AIRPORTS
GO

SELECT * from Airports_Source

truncate table Airports_Source

-------------------------------------------------------
use FLIGHT_FLIGHTS
GO


select * from Flights_Source

truncate table Flights_Source


-------------------------------------------------------
use FLIGHT_NDS
GO

SELECT * FROM Airlines_NDS
SELECT * FROM Airports_NDS
SELECT * FROM Flights_NDS

update Airlines_NDS
set UpdatedAt = GETDATE(), AirlineName = 'American Airlines Inc.' 
where AirlineCode = 'AA' and SourceID = 1

------------------------------------------------------
use FLIGHT_DDS
go

select * from Dim_Airlines
select * from Dim_Airports
select count(*) from Fact_Flights
select * from Dim_Date
select * from Dim_TimeBuckets

-----------------------------------------------------
use FLIGHT_DQ	
go

select * from DQ_RowRejected where batchID = 818084667 order by ErrorCode 

select * from DQ_ErrorLog

--truncate table DQ_Rules
truncate table DQ_RowRejected
truncate table DQ_ErrorLog
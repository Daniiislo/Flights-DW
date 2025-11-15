use FLIGHT_METADATA
go

update DataFlow
set CET = '2000-01-01 00:00:00', LSET = '2000-01-01 00:00:00'

select * from DataFlow

use FLIGHT_STAGE
go

select * from Airlines_Stage

truncate table airlines_stage

use FLIGHT_AIRLINES
GO

SELECT * from Airlines_Source

truncate table airlines_source


use FLIGHT_NDS
GO

SELECT * FROM Airlines_NDS
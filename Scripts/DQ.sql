--=========================================================
--CREATE DATA QUALITY DATABASE
--=========================================================
USE MASTER;
GO

CREATE DATABASE FLIGHT_DQ;
GO

USE FLIGHT_DQ;
GO

CREATE TABLE DQ_Rules (
    RuleID INT IDENTITY PRIMARY KEY,
    RuleCode VARCHAR(50) NOT NULL UNIQUE,        -- BR001, BR002...
    TableName NVARCHAR(200) NOT NULL,      -- Customer_Stage (là giá trị bảng nơi mà dữ liệu đang ở, vd trong của mình là bảng ở stage)
    ColumnName NVARCHAR(200) NULL,         -- Phone, Name...
    RuleDescription NVARCHAR(500),         -- Mô tả rule
    RuleExpression NVARCHAR(1000),         -- Công thức check
    Severity VARCHAR(50) DEFAULT 'ERROR', -- ERROR / WARNING
    IsActive BIT DEFAULT 1,               -- 1=áp dụng, 0=bỏ
    CreatedAt DATETIME DEFAULT GETDATE()
);

------------------------------------------------------------
-- Insert DQ_Rules data
------------------------------------------------------------
-- Khi insert vào DQ_RowRejected cần có ErrorCode, nếu là lỗi từ SSIS sẽ có sẵn ErrorCode, còn đây là lỗi của Bussiness, nên phải lấy ErrorCode là RuleCode bỏ vào
INSERT INTO DQ_Rules (RuleCode, TableName, ColumnName, RuleDescription, RuleExpression, Severity)
VALUES
('BR001', 'Airlines_Stage', 'IATA_Code', 'IATA Code for Airline must be 2 characters', 'LEN(IATA_Code) <> 2', 'ERROR'),
('BR002', 'Airlines_Stage', '', 'Null column', '', 'ERROR'),

('BR003', 'Airports_Stage', 'IATA_Code', 'IATA Code for Airport must be 3 characters', 'LEN(IATA_Code) <> 3', 'ERROR'),

('BR004', 'Flights_Stage', 'AIRLINE', 'AIRLINE must be 2 characters', 'LEN(AIRLINE) <> 2', 'ERROR'),
('BR005', 'Flights_Stage', 'ORIGIN_AIRPORT', 'ORIGIN_AIRPORT must be 3 characters', 'LEN(ORIGIN_AIRPORT) <> 3', 'ERROR'),
('BR006', 'Flights_Stage', 'DESTINATION_AIRPORT', 'DESTINATION_AIRPORT must be 3 characters', 'LEN(DESTINATION_AIRPORT) <> 3', 'ERROR'),

('BR007', 'Flights_Stage', 'AIRLINE', 'AIRLINE must exist in Airlines_NDS', 'AIRLINE (Stage) <> AirlineCode (NDS) || SourceID (Stage) <> SourceID (NDS)', 'ERROR'),
('BR008', 'Flights_Stage', 'ORIGIN_AIRPORT', 'ORIGIN_AIRPORT must exist in Airports_NDS', 'ORIGIN_AIRPORT (Stage) <> AirportCode (NDS) || SourceID (Stage) <> SourceID (NDS)', 'ERROR'),
('BR009', 'Flights_Stage', 'DESTINATION_AIRPORT', 'DESTINATION_AIRPORT must exist in Airports_NDS', 'DESTINATION_AIRPORT (Stage) <> AirportCode (NDS) || SourceID (Stage) <> SourceID (NDS)', 'ERROR'),

('BR0010', 'Flights_Stage', 'DAY_OF_WEEK', 'DAY_OF_WEEK must between 1 and 7', 'DAY_OF_WEEK <1 || DAY_OF_WEEK >7', 'ERROR'),
('BR0011', 'Flights_Stage', NULL, 'SCHEDULED_DEPARTURE and SCHEDULED_ARRIVAL must exist', 'ISNULL(SCHEDULED_DEPARTURE) || ISNULL(SCHEDULED_ARRIVAL)', 'ERROR'),
('BR0012', 'Flights_Stage', NULL, 'Check constraint CK_Flights_NDS_ArrivalDelay_ByStatus', '(DIVERTED||CANCELLED)&&!ISNULL(ARRIVAL_TIME)', 'ERROR'),
('BR0013', 'Flights_Stage', NULL, 'Check constraint CK_Flights_NDS_Elapsed_Composition', '(Status IN (''OTP'',''Delayed'') AND (ELAPSED_TIME IS NULL OR TAXI_OUT IS NULL OR AIR_TIME IS NULL OR TAXI_IN IS NULL OR ElapsedTime <> TaxiOut + AirTime + TaxiIn)) OR (Status IN (''Cancelled'',''Diverted'') AND (ELAPSED_TIME IS NOT NULL OR TAXI_OUT IS NOT NULL OR AIR_TIME IS NOT NULL OR TAXI_IN IS NOT NULL))', 'ERROR'),
('BR0014', 'Flights_Stage', NULL, 'Check constraint CK_Flights_NDS_CancelReason_OnlyWhenCancelled', '(Status = ''Cancelled'' AND CancellationReason NOT IN (''A'',''B'',''C'')) OR (Status <> ''Cancelled'' AND CancellationReason IS NOT NULL)', 'ERROR'),
('BR0015', 'Flights_Stage', NULL, 'Check constraint CK_Flights_NDS_Times_WhenCancelled', '(Status IN ("Cancelled","Diverted") && (!ISNULL(DEPARTURE_TIME) || !ISNULL(WHEELS_OFF) || !ISNULL(WHEELS_ON) || !ISNULL(ARRIVAL_TIME))) || (Status IN ("OTP","Delayed") && (ISNULL(DEPARTURE_TIME) || ISNULL(WHEELS_OFF) || ISNULL(WHEELS_ON) || ISNULL(ARRIVAL_TIME)))', 'ERROR'),
('BR0016', 'Flights_Stage', 'SCHEDULED_DEPARTURE', 'SCHEDULED_DEPARTURE must be HHMM', 'LEN(SCHEDULED_DEPARTURE) <> 4 OR SCHEDULED_DEPARTURE NOT LIKE ''[0-2][0-5][0-9][0-9]''', 'ERROR'),
('BR0017', 'Flights_Stage', 'DEPARTURE_TIME', 'DEPARTURE_TIME must be HHMM', 'LEN(DEPARTURE_TIME) <> 4 OR DEPARTURE_TIME NOT LIKE ''[0-2][0-5][0-9][0-9]''', 'ERROR'),
('BR0018', 'Flights_Stage', 'WHEELS_OFF', 'WHEELS_OFF must be HHMM', 'LEN(WHEELS_OFF) <> 4 OR WHEELS_OFF NOT LIKE ''[0-2][0-5][0-9][0-9]''', 'ERROR'),
('BR0019', 'Flights_Stage', 'WHEELS_ON', 'WHEELS_ON must be HHMM', 'LEN(WHEELS_ON) <> 4 OR WHEELS_ON NOT LIKE ''[0-2][0-5][0-9][0-9]''', 'ERROR'),
('BR0020', 'Flights_Stage', 'SCHEDULED_ARRIVAL', 'SCHEDULED_ARRIVAL must be HHMM', 'LEN(SCHEDULED_ARRIVAL) <> 4 OR SCHEDULED_ARRIVAL NOT LIKE ''[0-2][0-5][0-9][0-9]''', 'ERROR'),
('BR0021', 'Flights_Stage', 'ARRIVAL_TIME', 'ARRIVAL_TIME must be HHMM', 'LEN(ARRIVAL_TIME) <> 4 OR ARRIVAL_TIME NOT LIKE ''[0-2][0-5][0-9][0-9]''', 'ERROR'),
-- 1: IATA_code khác 3 ký tự => ERROR
('BR0022', 'Airports_Stage', 'IATA_Code', 'IATA_code must have 3 character', 
 'LEN(LTRIM(RTRIM(IATA_Code))) <> 3', 'ERROR'),

-- 2: IATA 3 ký tự nhưng không chứa digit (phải là chữ A-Z) => ERROR
('BR0023', 'Airports_Stage', 'IATA_Code', 'IATA_code 3 character between A-Z (not contain digit/ special character)', 
 'IATA_Code NOT LIKE ''[A-Z][A-Z][A-Z]''', 'ERROR'),

-- 3: Không được NULL
 ('BR0024', 'Airports_Stage', '', 'Null column', '', 'ERROR'),

-- 4: Longitude nằm trong [-180, 180]
('BR0025', 'Airports_Stage', 'Longitude', N'Longitude between -180 .. 180', 
 'Longitude < -180 OR Longitude > 180', 'ERROR'),

-- 5: Latitude nằm trong [-90, 90]
('BR0026', 'Airports_Stage', 'Latitude', N'Latitude between -90 .. 90', 
 'Latitude < -90 OR Latitude > 90', 'ERROR');

------------------------------------------------------------
--DQ_RowRejected lưu trữ từng dòng dữ liệu có lỗi
------------------------------------------------------------
CREATE TABLE DQ_RowRejected (
    RejectID INT IDENTITY PRIMARY KEY,
    BatchID INT NOT NULL,
    PackageName NVARCHAR(200),           -- System::PackageName
    ExecutionID UNIQUEIDENTIFIER,        -- System::ExecutionInstanceGUID
    SourceTable NVARCHAR(200),
    TargetTable NVARCHAR(200),
    ErrorCode VARCHAR(50),
    ErrorMessage NVARCHAR(500),
    RowData NVARCHAR(MAX),               -- Tạo JSON hoặc CSV để lưu lại data lỗi
    CreatedAt DATETIME DEFAULT GETDATE()
);


/*
Cách tính BatchID: (DT_I4)(DT_I8)DATEDIFF("s", (DT_DBTIMESTAMP)"2000-01-01", GETDATE())
-> Cho ra BatchID = số giây từ 2000-01-01 đến thời điểm hiện tại
*/

--------------------------------------------------------------------------
--DQ_ErrorLog lưu trữ tổng quan thông tin về số lỗi của 1 package khi chạy
--------------------------------------------------------------------------
CREATE TABLE DQ_ErrorLog (
    ErrorLogID INT IDENTITY PRIMARY KEY,
    BatchID INT,
    PackageName NVARCHAR(200),
    SourceTable NVARCHAR(200),
    TargetTable NVARCHAR(200),
    ErrorCount INT,
    LoadDate DATETIME DEFAULT GETDATE()
);

/*
ErrorCount lấy bằng component Row Count trong Data Flow
→ gắn vào biến User::ErrorCount.
*/



USE MASTER
GO

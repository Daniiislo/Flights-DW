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
    RuleCode VARCHAR(50) NOT NULL,        -- BR001, BR002...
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
('BR001', 'Airlines_Stage', 'IATA_Code', 'IATA Code for Airline must be 2 characters', 'LEN(IATACode) <> 2', 'ERROR'),
('BR002', 'Airlines_Stage', '', 'Null column', '', 'ERROR'),
('BR003', 'Airlines_Stage', 'IATA_Code', 'IATA Code for Airport must be 3 characters', 'LEN(IATACode) <> 3', 'ERROR');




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
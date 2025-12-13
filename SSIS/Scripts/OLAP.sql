----------------------------------
-- Online Analytical Processing --
----------------------------------
USE FLIGHT_DDS;
GO

/* ============================================================
   1) Flights by Year/Quarter/Month using ROLLUP (OLAP hierarchy)
   - Emits rows at Month, Quarter, Year, and Grand Total levels
   - GROUPING() flags to distinguish subtotal/grand total rows
============================================================ */
CREATE OR ALTER VIEW dbo.vw_Flights_ByTime_Rollup
AS
SELECT
    d.[Year],
    d.[Quarter],
    d.[Month],
    COUNT_BIG(*) AS FlightCount,
    GROUPING(d.[Year])   AS IsYearSubtotal,
    GROUPING(d.[Quarter]) AS IsQuarterSubtotal,
    GROUPING(d.[Month])   AS IsMonthSubtotal
FROM dbo.Fact_Flight f
JOIN dbo.Dim_Date d ON d.DateKey = f.DateKey
GROUP BY ROLLUP (d.[Year], d.[Quarter], d.[Month]);
GO

/* ============================================================
   2) OTP by Airline with GROUPING SETS over time levels
   - Valid flights only (OTP/Delayed)
   - Provides per-Airline metrics at Month, Year, and All-Time
============================================================ */
CREATE OR ALTER VIEW dbo.vw_Airline_OTP_ByTime
AS
SELECT
    a.AirlineKey,
    a.AirlineCode,
    a.AirlineName,
    d.[Year],
    d.[Month],
    SUM(CASE WHEN f.Status='OTP' THEN 1 ELSE 0 END) AS OTP_Count,
    COUNT(*) AS ValidFlights,
    SUM(CASE WHEN f.Status='OTP' THEN 1 ELSE 0 END) * 1.0 / NULLIF(COUNT(*),0) AS OTP_Rate,
    GROUPING(d.[Year])  AS IsYearSubtotal,
    GROUPING(d.[Month]) AS IsMonthSubtotal
FROM dbo.Fact_Flight f
JOIN dbo.Dim_Airline a ON a.AirlineKey = f.AirlineKey
JOIN dbo.Dim_Date d     ON d.DateKey     = f.DateKey
WHERE f.Status IN ('OTP','Delayed')
GROUP BY GROUPING SETS (
    (a.AirlineKey, a.AirlineCode, a.AirlineName, d.[Year], d.[Month]),
    (a.AirlineKey, a.AirlineCode, a.AirlineName, d.[Year]),
    (a.AirlineKey, a.AirlineCode, a.AirlineName)
);
GO

/* ============================================================
   3) Top 5 Airlines by flights per Year (window function)
   - Uses ROW_NUMBER() to rank airlines within each Year
============================================================ */
CREATE OR ALTER VIEW dbo.vw_Top5_Airlines_ByYear
AS
WITH base AS (
  SELECT
      d.[Year],
      a.AirlineKey,
      a.AirlineCode,
      a.AirlineName,
      COUNT_BIG(*) AS FlightCount
  FROM dbo.Fact_Flight f
  JOIN dbo.Dim_Date d    ON d.DateKey    = f.DateKey
  JOIN dbo.Dim_Airline a ON a.AirlineKey = f.AirlineKey
  GROUP BY d.[Year], a.AirlineKey, a.AirlineCode, a.AirlineName
),
ranked AS (
  SELECT b.*,
         ROW_NUMBER() OVER (PARTITION BY b.[Year] ORDER BY b.FlightCount DESC, b.AirlineKey) AS rn
  FROM base b
)
SELECT *
FROM ranked
WHERE rn <= 5;
GO

/* ============================================================
   4) Cancellation breakdown by Reason per Year (GROUPING SETS)
   - Share is computed per Year via window SUM() OVER
============================================================ */
CREATE OR ALTER VIEW dbo.vw_Cancellation_ByReason_Yearly
AS
SELECT
    d.[Year],
    f.CancellationReason,                -- A/B/C
    COUNT_BIG(*) AS CancelledCount,
    COUNT_BIG(*) * 1.0 / NULLIF(SUM(COUNT_BIG(*)) OVER (PARTITION BY d.[Year]), 0) AS CancelledShareInYear
FROM dbo.Fact_Flight f
JOIN dbo.Dim_Date d ON d.DateKey = f.DateKey
WHERE f.Status = 'Cancelled'
GROUP BY d.[Year], f.CancellationReason;
GO

/* ============================================================
   5) Average delays by ORIGIN / DESTINATION with time rollups
   - Valid flights only
   - GROUPING SETS for (Year, Month) levels
============================================================ */
CREATE OR ALTER VIEW dbo.vw_Delay_ByOrigin_Rollup
AS
SELECT
    o.AirportKey      AS OriginAirportKey,
    o.AirportCode     AS OriginAirportCode,
    o.AirportName     AS OriginAirportName,
    o.City            AS OriginCity,
    o.State           AS OriginState,
    d.[Year],
    d.[Month],
    AVG(CAST(f.DepartureDelay AS FLOAT)) AS AvgDepartureDelayMin,
    AVG(CAST(f.ArrivalDelay   AS FLOAT)) AS AvgArrivalDelay_fromOrigin,
    COUNT_BIG(*) AS Flights,
    GROUPING(d.[Year])  AS IsYearSubtotal,
    GROUPING(d.[Month]) AS IsMonthSubtotal
FROM dbo.Fact_Flight f
JOIN dbo.Dim_Airport o ON o.AirportKey = f.OriginAirportKey
JOIN dbo.Dim_Date d     ON d.DateKey    = f.DateKey
WHERE f.Status IN ('OTP','Delayed')
GROUP BY o.AirportKey, o.AirportCode, o.AirportName, o.City, o.State,
         GROUPING SETS ((d.[Year], d.[Month]), (d.[Year]), ());
GO

CREATE OR ALTER VIEW dbo.vw_Delay_ByDestination_Rollup
AS
SELECT
    da.AirportKey      AS DestinationAirportKey,
    da.AirportCode     AS DestinationAirportCode,
    da.AirportName     AS DestinationAirportName,
    da.City            AS DestinationCity,
    da.State           AS DestinationState,
    d.[Year],
    d.[Month],
    AVG(CAST(f.ArrivalDelay   AS FLOAT)) AS AvgArrivalDelayMin,
    AVG(CAST(f.DepartureDelay AS FLOAT)) AS AvgDepartureDelay_intoDest,
    COUNT_BIG(*) AS Flights,
    GROUPING(d.[Year])  AS IsYearSubtotal,
    GROUPING(d.[Month]) AS IsMonthSubtotal
FROM dbo.Fact_Flight f
JOIN dbo.Dim_Airport da ON da.AirportKey = f.DestinationAirportKey
JOIN dbo.Dim_Date d      ON d.DateKey     = f.DateKey
WHERE f.Status IN ('OTP','Delayed')
GROUP BY da.AirportKey, da.AirportCode, da.AirportName, da.City, da.State,
         GROUPING SETS ((d.[Year], d.[Month]), (d.[Year]), ());
GO

/* ============================================================
   6) Delay by Time Bucket (ROLLUP on BucketType->Bucket)
============================================================ */
CREATE OR ALTER VIEW dbo.vw_TimeBucket_Delay_Rollup
AS
SELECT
    tb.[Type]  AS BucketType,
    tb.Bucket,
    COUNT_BIG(*) AS Flights,
    SUM(CASE WHEN f.Status='Delayed' THEN 1 ELSE 0 END) * 1.0 / NULLIF(COUNT(*),0) AS DelayRate,
    AVG(CAST(f.ArrivalDelay AS FLOAT)) AS AvgArrivalDelayMin,
    GROUPING(tb.[Type])  AS IsTypeSubtotal,
    GROUPING(tb.Bucket)  AS IsBucketSubtotal
FROM dbo.Fact_Flight f
JOIN dbo.Dim_TimeBucket tb ON tb.TimeBucketKey = f.TimeBucketKey
WHERE f.Status IN ('OTP','Delayed')
GROUP BY ROLLUP (tb.[Type], tb.Bucket);
GO

/* ============================================================
   7) Seasonal delay trend (Year/Month/Season GROUPING SETS)
============================================================ */
CREATE OR ALTER VIEW dbo.vw_Seasonal_Delay_Trend_OLAP
AS
SELECT
    d.[Year],
    d.[Month],
    d.MonthName,
    d.Season,
    COUNT_BIG(*) AS Flights,
    SUM(CASE WHEN f.Status='Delayed' THEN 1 ELSE 0 END) * 1.0 / NULLIF(COUNT(*),0) AS DelayRate,
    AVG(CAST(f.ArrivalDelay AS FLOAT)) AS AvgArrivalDelayMin,
    GROUPING(d.[Year])  AS IsYearSubtotal,
    GROUPING(d.[Month]) AS IsMonthSubtotal
FROM dbo.Fact_Flight f
JOIN dbo.Dim_Date d ON d.DateKey = f.DateKey
WHERE f.Status IN ('OTP','Delayed')
GROUP BY GROUPING SETS (
    (d.[Year], d.[Month], d.MonthName, d.Season),
    (d.[Year], d.Season),
    (d.Season),
    ()
);
GO

/* ============================================================
   8) Delay Cause CUBE (UNPIVOT -> CUBE over Cause x Year x Airline)
   - Valid flights only
   - Summaries available at multiple combinations thanks to CUBE
============================================================ */
CREATE OR ALTER VIEW dbo.vw_DelayCause_Cube
AS
WITH U AS (
  SELECT
      f.FlightKey,
      d.[Year],
      a.AirlineKey, a.AirlineCode, a.AirlineName,
      o.AirportKey AS OriginAirportKey, o.AirportCode AS OriginAirportCode,
      da.AirportKey AS DestinationAirportKey, da.AirportCode AS DestinationAirportCode,
      Cause,
      DelayMin
  FROM dbo.Fact_Flight f
  JOIN dbo.Dim_Date d     ON d.DateKey     = f.DateKey
  JOIN dbo.Dim_Airline a  ON a.AirlineKey  = f.AirlineKey
  JOIN dbo.Dim_Airport o  ON o.AirportKey  = f.OriginAirportKey
  JOIN dbo.Dim_Airport da ON da.AirportKey = f.DestinationAirportKey
  CROSS APPLY (VALUES
      ('AIRLINE',       f.AirlineDelay),
      ('WEATHER',       f.WeatherDelay),
      ('NAS',           f.AirSystemDelay),
      ('SECURITY',      f.SecurityDelay),
      ('LATE_AIRCRAFT', f.LateAircraftDelay)
  ) v(Cause, DelayMin)
  WHERE f.Status IN ('OTP','Delayed')
)
SELECT
    U.[Year],
    U.AirlineKey, U.AirlineCode, U.AirlineName,
    U.Cause,
    SUM(CAST(U.DelayMin AS BIGINT)) AS SumDelayMin,
    COUNT_BIG(*) AS RowsAggregated,
    GROUPING(U.[Year])       AS IsYearSubtotal,
    GROUPING(U.AirlineKey)   AS IsAirlineSubtotal,
    GROUPING(U.Cause)        AS IsCauseSubtotal
FROM U
GROUP BY CUBE (U.[Year], U.AirlineKey, U.AirlineCode, U.AirlineName, U.Cause);
GO

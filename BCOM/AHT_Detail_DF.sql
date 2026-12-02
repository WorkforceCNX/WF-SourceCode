WITH
Staff_RAW AS ( 
SELECT [Employee_ID], [Wave #], [Role], [Booking Login ID], [Language Start Date], [TED Name], [CUIC Name], [EnterpriseName], [Hire_Date], [PST_Start_Date], [Production_Start_Date], [Designation], [cnx_email], [Booking Email], [Full name], [IEX], [serial_number], [BKN_ID], [Extension Number] FROM BCOM.Staff 
),
ROSTER_RAW AS ( 
SELECT 
[Shift], [Shift_type], [Original_Shift], [LOB], [week_shift], [week_off], [TL_ID], [TL_Name], [OM_ID], [OM_Name], [DPE_ID], [DPE_Name], [Site], 
[Emp ID], [Emp_Name], [Wave], [Booking Login ID], [TED Name], [cnx_email], [Booking Email], [CUIC Name], [PST_Start_Date], [Production_Start_Date], [Date], [Tenure], 
[Tenure days], [Week_num], [Shift_definition], [YEAR], [MONTH], [Week_day], [Termination/Transfer], [LOB Group], [ScheduleSeconds(s)], [Work Type] 
FROM BCOM.Schedule WHERE [Date] >= '2026-01-01'
),
AHT_RAW AS (
Select 
YEAR(BCOM.AHT2.[Date]) AS [YEAR],
MONTH(BCOM.AHT2.[Date]) AS [MONTH],
BCOM.AHT2.[Date], 
CASE 
	WHEN FORMAT(DATEPART(ISO_WEEK, BCOM.AHT2.[Date]),'00') < 3 AND MONTH(BCOM.AHT2.[Date]) > 10
	THEN CONCAT(YEAR(BCOM.AHT2.[Date])+1, FORMAT(DATEPART(ISO_WEEK, BCOM.AHT2.[Date]),'00'))
	ELSE CONCAT(YEAR(BCOM.AHT2.[Date]), FORMAT(DATEPART(ISO_WEEK, BCOM.AHT2.[Date]),'00'))
	END AS [Week_num],
Staff_RAW.[Employee_ID], ROSTER_RAW.[LOB], ROSTER_RAW.[LOB Group], Staff_RAW.[Wave #], ROSTER_RAW.[Tenure], ROSTER_RAW.[Tenure days], [Agent Name Display] AS [TED_Name], ROSTER_RAW.[TL_Name], ROSTER_RAW.[OM_Name], ROSTER_RAW.[DPE_Name], [Answered Language Name] AS [Language],
(Case When [Measure Names] = 'Talk Time' then [Measure Values] else 0 end) AS [Talk_Time(s)],
(Case When [Measure Names] = 'Total Inbound Calls' then [Measure Values] else 0 end) AS [Talk_Count],
(Case When [Measure Names] = 'After Call Work Time' then [Measure Values] else 0 end) AS [Wrap_Time(s)],
(Case When [Measure Names] = 'Total Inbound Calls' then [Measure Values] else 0 end) AS [Wrap_Count],
(Case When [Measure Names] = 'Hold Time' then [Measure Values] else 0 end) AS [Hold_Time(s)],
(Case When [Measure Names] = 'Total Inbound Calls' then [Measure Values] else 0 end) AS [Hold_Count],
(Case When [Measure Names] = 'Inbound Handling Time' then [Measure Values] else 0 end) AS [Total_IB(s)],
(Case When [Measure Names] = 'Total Handling Time' then [Measure Values] else 0 end) AS [AHT_Phone_time(s)],
(Case When [Measure Names] = 'Total Inbound Calls' then [Measure Values] else 0 end) AS [AHT_Phone_Count],
(Case When [Measure Names] = 'Total Handling Time (seconds)' then [Measure Values] else 0 end) AS [AHT_NonPhone_time(s)],
(Case When [Measure Names] = 'Number of handled items' then [Measure Values] else 0 end) AS [AHT_NonPhone_Count],
(Case When [Measure Names] = 'Number of handled Chat items' then [Measure Values] else 0 end) AS [LC_Count],
(Case When [Measure Names] = 'Total LiveChat Handling Time (seconds)' then [Measure Values] else 0 end) AS [LC_Handling(s)],
(Case When [Measure Names] = 'LiveChat After Call Work Time' then [Measure Values] else 0 end) AS [LC_ACW(s)],
(Case When [Measure Names] = 'LiveChat Hold Time' then [Measure Values] else 0 end) AS [LC_Hold(s)],
(Case When [Measure Names] = 'LiveChat Talk Time' then [Measure Values] else 0 end) AS [LC_Talk(s)],
(Case When [Measure Names] = 'Total LiveChat Handling Time (seconds)' then [Measure Values] else 0 end) + (Case When [Measure Names] = 'Total Handling Time' then [Measure Values] else 0 end) + (Case When [Measure Names] = 'Total Handling Time (seconds)' then [Measure Values] else 0 end) AS [Overall_AHT_Time],
(Case When [Measure Names] = 'Number of handled Chat items' then [Measure Values] else 0 end) + (Case When [Measure Names] = 'Total Inbound Calls' then [Measure Values] else 0 end) + (Case When [Measure Names] = 'Number of handled items' then [Measure Values] else 0 end) AS [Overall_AHT_Count]
From BCOM.AHT2
LEFT JOIN Staff_RAW ON [Agent Name Display] = Staff_RAW.[TED Name]
LEFT JOIN ROSTER_RAW ON Staff_RAW.[Employee_ID] = ROSTER_RAW.[Emp ID] AND BCOM.AHT2.[Date] = ROSTER_RAW.[Date]
WHERE Staff_RAW.[Employee_ID] IS NOT NULL
)
SELECT * FROM AHT_RAW
Where [Date] >= '2026-01-01'
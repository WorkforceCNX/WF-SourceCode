WITH
-- Create BCOM.RegisteredOT (RAW)
RegisteredOT_RAW AS (
SELECT [Date], [Emp ID], [OT]*3600 AS [OT_Registered(s)], [Type] AS [OT_Registered_Type] FROM BCOM.RegisteredOT
),
-- Create BCOM.ROSTER 1 (RAW)
ROSTER_RAW AS (
SELECT 
[Shift], [Shift_type], [Original_Shift], [LOB], [week_shift], [week_off], [TL_ID], [TL_Name], [OM_ID], [OM_Name], [DPE_ID], [DPE_Name], [Site], 
[Emp ID], [Emp_Name], [Wave], [Booking Login ID], [TED Name], [cnx_email], [Booking Email], [CUIC Name], [PST_Start_Date], [Production_Start_Date], [Date], [Tenure], 
[Tenure days], [Week_num], [Shift_definition], [YEAR], [MONTH], [Week_day], [Termination/Transfer], [LOB Group], [ScheduleSeconds(s)], [Work Type] 
FROM BCOM.Schedule WHERE [Date] >= '2026-01-01'
),
-- Create BCOM.EPS 1 (RAW)
EPS_RAW AS ( 
SELECT [Username], [Session Login], [Session Logout], [Session Time], [BPE Code], [Total Time], [SessionLogin_VN], CAST([SessionLogin_VN] AS DATE) AS [Date_Login_VN], DATEADD(DAY, -1, CAST([SessionLogin_VN] AS DATE)) AS [PreviousDate_Login_VN], CAST([SessionLogin_VN] AS TIME) AS [Time_Login_VN], [SessionLogout_VN], CAST([SessionLogout_VN] AS DATE) AS [Date_Logout_VN], CAST([SessionLogout_VN] AS TIME) AS [Time_Logout_VN], [NightTime], [DayTime], [Night_BPE], [Day_BPE] FROM BCOM.EPS 
),
-- Create BCOM.Staff 1 (RAW)
Staff_RAW AS ( 
SELECT [Employee_ID], [Wave #], [Role], [Booking Login ID], [Language Start Date], [TED Name], [CUIC Name], [EnterpriseName], [Hire_Date], [PST_Start_Date], [Production_Start_Date], [Designation], [cnx_email], [Booking Email], [Full name], [IEX], [serial_number], [BKN_ID], [Extension Number] FROM BCOM.Staff 
),
-- Create BCOM.EPS 2 (Add: Shift)
EPS_RAW2 AS ( 
SELECT 
ROSTER_RAW.[Shift], ROSTER_RAW.[Shift_type], Staff_RAW.[Employee_ID], EPS_RAW.[Username], EPS_RAW.[Session Login], EPS_RAW.[Session Logout], EPS_RAW.[Session Time], EPS_RAW.[BPE Code], EPS_RAW.[Total Time], EPS_RAW.[SessionLogin_VN], EPS_RAW.[Date_Login_VN], 
EPS_RAW.[PreviousDate_Login_VN], EPS_RAW.[Time_Login_VN], EPS_RAW.[SessionLogout_VN], EPS_RAW.[Date_Logout_VN], EPS_RAW.[Time_Logout_VN], EPS_RAW.[NightTime], EPS_RAW.[DayTime], EPS_RAW.[Night_BPE], EPS_RAW.[Day_BPE] 
FROM EPS_RAW
LEFT JOIN Staff_RAW ON EPS_RAW.[Username] = Staff_RAW.[Booking Login ID] 
LEFT JOIN ROSTER_RAW ON Staff_RAW.[Employee_ID] = ROSTER_RAW.[Emp ID] And EPS_RAW.[Date_Login_VN] = ROSTER_RAW.[Date] ),
-- Create BCOM.EPS 3 (Add: Final Date)
EPS_RAW3 AS (
SELECT
EPS_RAW2.[Shift], EPS_RAW2.[Shift_type], ROSTER_RAW.[Shift] AS [Shift-1], ROSTER_RAW.[Shift_type] AS [Shifttype-1], 
CASE 
WHEN (EPS_RAW2.[Shift_type] IS NULL OR EPS_RAW2.[Shift_type] <> 'DS')
AND ROSTER_RAW.[Shift_type] = 'NS'
AND EPS_RAW2.[Time_Login_VN] < '12:00:00'
THEN EPS_RAW2.[PreviousDate_Login_VN] 
ELSE EPS_RAW2.[Date_Login_VN] END AS [Date],
EPS_RAW2.[Employee_ID], EPS_RAW2.[Username], EPS_RAW2.[Session Login], EPS_RAW2.[Session Logout], EPS_RAW2.[Session Time], EPS_RAW2.[BPE Code], 
EPS_RAW2.[Total Time], EPS_RAW2.[SessionLogin_VN], EPS_RAW2.[Date_Login_VN], EPS_RAW2.[PreviousDate_Login_VN], EPS_RAW2.[Time_Login_VN], EPS_RAW2.[SessionLogout_VN], 
EPS_RAW2.[Date_Logout_VN], EPS_RAW2.[Time_Logout_VN], EPS_RAW2.[NightTime], EPS_RAW2.[DayTime], EPS_RAW2.[Night_BPE], EPS_RAW2.[Day_BPE] 
FROM EPS_RAW2
LEFT JOIN ROSTER_RAW ON EPS_RAW2.[Employee_ID] = ROSTER_RAW.[Emp ID] And EPS_RAW2.[PreviousDate_Login_VN] = ROSTER_RAW.[Date]
),
-- Create BCOM.EPS 4 (Add: Data's Pivoted)
EPS_RAW4 AS (
SELECT 
EPS_RAW3.[Date], EPS_RAW3.[Employee_ID], 
/*Set up Login Logout*/
MIN(EPS_RAW3.[SessionLogin_VN]) AS [Login], MAX(EPS_RAW3.[SessionLogout_VN]) AS [Logout],
/*Set up StaffTime*/
SUM(EPS_RAW3.[Total Time]) AS [StaffTime(s)], SUM(EPS_RAW3.[Night_BPE]) AS [Night_StaffTime(s)], SUM(EPS_RAW3.[Day_BPE]) AS [Day_StaffTime(s)],  
/*Set up Break*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Break' then EPS_RAW3.[Total Time] else Null end) as [Break(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Break' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Break(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Break' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Break(s)],
/*Set up Global Support*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Global Support' then EPS_RAW3.[Total Time] else Null end) as [Global_Support(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Global Support' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Global_Support(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Global Support' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Global_Support(s)],
/*Set up Loaner*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Loaner' then EPS_RAW3.[Total Time] else Null end) as [Loaner(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Loaner' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Loaner(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Loaner' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Loaner(s)],
/*Set up Lunch*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Lunch' then EPS_RAW3.[Total Time] else Null end) as [Lunch(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Lunch' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Lunch(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Lunch' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Lunch(s)],
/*Set up Mass Issue*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Mass Issue' then EPS_RAW3.[Total Time] else Null end) as [Mass_Issue(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Mass Issue' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Mass_Issue(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Mass Issue' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Mass_Issue(s)],
/*Set up Meeting*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Meeting' then EPS_RAW3.[Total Time] else Null end) as [Meeting(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Meeting' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Meeting(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Meeting' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Meeting(s)],
/*Set up Moderation*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Moderation' then EPS_RAW3.[Total Time] else Null end) as [Moderation(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Moderation' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Moderation(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Moderation' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Moderation(s)],
/*Set up New Hire Training*/
SUM(Case When EPS_RAW3.[BPE Code] = 'New Hire Training' then EPS_RAW3.[Total Time] else Null end) as [New_Hire_Training(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'New Hire Training' then EPS_RAW3.[Night_BPE] else Null end) as [Night_New_Hire_Training(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'New Hire Training' then EPS_RAW3.[Day_BPE] else Null end) as [Day_New_Hire_Training(s)],
/*Set up Not Working Yet*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Not Working Yet' then EPS_RAW3.[Total Time] else Null end) as [Not_Working_Yet(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Not Working Yet' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Not_Working_Yet(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Not Working Yet' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Not_Working_Yet(s)],
/*Set up Payment Processing*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Payment Processing' then EPS_RAW3.[Total Time] else Null end) as [Payment_Processing(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Payment Processing' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Payment_Processing(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Payment Processing' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Payment_Processing(s)],
/*Set up Personal Time*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Personal Time' then EPS_RAW3.[Total Time] else Null end) as [Personal_Time(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Personal Time' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Personal_Time(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Personal Time' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Personal_Time(s)],
/*Set up Picklist - off Phone*/
SUM(Case When EPS_RAW3.[BPE Code] In ('Picklist - off Phone', 'Picklist') then EPS_RAW3.[Total Time] else Null end) as [Picklist_off_Phone(s)],
SUM(Case When EPS_RAW3.[BPE Code] In ('Picklist - off Phone', 'Picklist') then EPS_RAW3.[Night_BPE] else Null end) as [Night_Picklist_off_Phone(s)],
SUM(Case When EPS_RAW3.[BPE Code] In ('Picklist - off Phone', 'Picklist') then EPS_RAW3.[Day_BPE] else Null end) as [Day_Picklist_off_Phone(s)],
/*Set up Project*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Project' then EPS_RAW3.[Total Time] else Null end) as [Project(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Project' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Project(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Project' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Project(s)],
/*Set up RONA*/
SUM(Case When EPS_RAW3.[BPE Code] = 'RONA' then EPS_RAW3.[Total Time] else Null end) as [RONA(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'RONA' then EPS_RAW3.[Night_BPE] else Null end) as [Night_RONA(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'RONA' then EPS_RAW3.[Day_BPE] else Null end) as [Day_RONA(s)],
/*Set up Ready or Talking*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Ready or Talking' then EPS_RAW3.[Total Time] else Null end) as [Ready_Talking(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Ready or Talking' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Ready_Talking(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Ready or Talking' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Ready_Talking(s)],
/*Set up Special Task*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Special Task' then EPS_RAW3.[Total Time] else Null end) as [Special_Task(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Special Task' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Special_Task(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Special Task' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Special_Task(s)],
/*Set up Technical Problems*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Technical Problems' then EPS_RAW3.[Total Time] else Null end) as [Technical_Problems(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Technical Problems' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Technical_Problems(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Technical Problems' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Technical_Problems(s)],
/*Set up Training*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Training' then EPS_RAW3.[Total Time] else Null end) as [Training(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Training' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Training(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Training' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Training(s)],
/*Set up Unscheduled Picklist*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Unscheduled Picklist' then EPS_RAW3.[Total Time] else Null end) as [Unscheduled_Picklist(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Unscheduled Picklist' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Unscheduled_Picklist(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Unscheduled Picklist' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Unscheduled_Picklist(s)],
/*Set up Work Council*/
SUM(Case When EPS_RAW3.[BPE Code] = 'Work Council' then EPS_RAW3.[Total Time] else Null end) as [Work_Council(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Work Council' then EPS_RAW3.[Night_BPE] else Null end) as [Night_Work_Council(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'Work Council' then EPS_RAW3.[Day_BPE] else Null end) as [Day_Work_Council(s)],
/*Set up On Contact Time*/
SUM(Case When EPS_RAW3.[BPE Code] = 'On Contact Time' then EPS_RAW3.[Total Time] else Null end) as [On_Contact_Time(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'On Contact Time' then EPS_RAW3.[Night_BPE] else Null end) as [Night_On_Contact_Time(s)],
SUM(Case When EPS_RAW3.[BPE Code] = 'On Contact Time' then EPS_RAW3.[Day_BPE] else Null end) as [Day_On_Contact_Time(s)]
FROM EPS_RAW3 GROUP BY EPS_RAW3.[Date], EPS_RAW3.[Employee_ID]
),
RosterOT AS ( 
SELECT ROSTER_RAW.[Date], ROSTER_RAW.[LOB],
-- Setup [ScheduleHours(H)]
Sum(CASE WHEN CHARINDEX('-', ROSTER_RAW.[Shift]) = 5 THEN 7.50 WHEN ROSTER_RAW.[Shift] IN ('HAL','HSL') THEN 3.75 ELSE 0 END) AS [ScheduleHours(H)],
-- Setup [IO_Standard(H)]
Sum(CASE WHEN CHARINDEX('-', ROSTER_RAW.[Shift]) = 5 THEN 8 WHEN ROSTER_RAW.[Shift] IN ('HAL','HSL') THEN 4 ELSE 0 END) AS [IO_Standard(H)],
-- Setup [IO_Standard_ExcluBreak(H)]
Sum(CASE WHEN CHARINDEX('-', ROSTER_RAW.[Shift]) = 5 THEN 7.5 WHEN ROSTER_RAW.[Shift] IN ('HAL','HSL') THEN 3.75 ELSE 0 END) AS [IO_Standard_ExcluBreak(H)],
-- Setup [SchedLeave(H)]
Sum(CASE WHEN ROSTER_RAW.[Shift] IN ('AL','UPL','CO','VGH') THEN 7.50 WHEN ROSTER_RAW.[Shift] IN ('HAL','HSL') THEN 3.75 ELSE 0 END) AS [SchedLeave(H)],
-- Setup [SchedUPL(H)]
Sum(CASE WHEN ROSTER_RAW.[Shift] IN ('UPL') THEN 7.50 WHEN ROSTER_RAW.[Shift] IN ('HSL') THEN 3.75 ELSE 0 END) AS [SchedUPL(H)],
-- Setup [Schedule HC]
Sum(CASE WHEN CHARINDEX('-', ROSTER_RAW.[Shift]) = 5 THEN 1.0  WHEN ROSTER_RAW.[Shift] IN ('HAL','HSL') THEN 0.5 ELSE 0 END) AS [Schedule HC],
-- Setup [Pega(H)]
Sum(CASE WHEN ROSTER_RAW.[Shift] = 'PEGA' THEN 7.50 ELSE 0 END) AS [PEGA(H)],
Sum(ISNULL(RegisteredOT_RAW.[OT_Registered(s)], 0))/ 3600 AS [OT(H)]
FROM ROSTER_RAW
LEFT JOIN RegisteredOT_RAW ON ROSTER_RAW.[Date] = RegisteredOT_RAW.[Date] AND ROSTER_RAW.[Emp ID] = RegisteredOT_RAW.[Emp ID]
GROUP BY ROSTER_RAW.[Date], ROSTER_RAW.[LOB]
),
Actual As (
Select
EPS_RAW4.[Date], ROSTER_RAW.[LOB],
(
SUM(ISNULL(CAST(EPS_RAW4.[On_Contact_Time(s)] AS DECIMAL),0)) + SUM(ISNULL(CAST(EPS_RAW4.[Ready_Talking(s)] AS DECIMAL),0)) + SUM(ISNULL(CAST(EPS_RAW4.[Picklist_off_Phone(s)] AS DECIMAL),0)) + SUM(ISNULL(CAST(EPS_RAW4.[Special_Task(s)] AS DECIMAL),0))
)/3600 AS [Act_Prod(H)],
(
SUM(ISNULL(CAST(EPS_RAW4.[Meeting(s)] AS DECIMAL),0)) + SUM(ISNULL(CAST(EPS_RAW4.[Training(s)] AS DECIMAL),0)) + SUM(ISNULL(CAST(EPS_RAW4.[New_Hire_Training(s)] AS DECIMAL),0)) 
)/3600 AS [Act_Downtime(H)]
From EPS_RAW4
LEFT JOIN ROSTER_RAW ON EPS_RAW4.[Date] = ROSTER_RAW.[Date] AND EPS_RAW4.[Employee_ID] = ROSTER_RAW.[Emp ID]
WHERE ROSTER_RAW.[LOB] Is Not Null And ROSTER_RAW.[Shift] <> 'New Hire Training'
GROUP BY EPS_RAW4.[Date], ROSTER_RAW.[LOB]
),
--Import DailyReq 📟
DailyReq As (
Select
CASE 
	WHEN FORMAT(DATEPART(ISO_WEEK,[Date]),'00') < 3 AND MONTH([Date]) > 10
	THEN CONCAT(YEAR([Date])+1, FORMAT(DATEPART(ISO_WEEK,[Date]),'00'))
	ELSE CONCAT(YEAR([Date]), FORMAT(DATEPART(ISO_WEEK,[Date]),'00'))
	END AS [Week_num],
[Date],
DATENAME(weekday, [Date]) AS [Week_day],
[LOB],
[Daily Requirement]-[Prod Requirement] As [Req_Downtime],
[Prod Requirement] As [Req_Prod],
[Daily Requirement] As [Req_Deli]
From BCOM.DailyReq 
),
--Import Shrinkplan 📟
Shrink As (
Select [Week],[LOB],[Ratio] FROM BCOM.ProjectedShrink
),
--Import Downtime 📟
Downtime as (
Select [Date],[LOB],
Sum( Case
When [Scheduled Activity] In ('Training Offline') 
Then [Length]*24 Else 0 End) As [Projected Training],
Sum( Case
When [Scheduled Activity] In ('Training','Training Q','Coaching 1:1','Team Meeting','Training U','Training N','Training A','Training B','Coaching 1:1 Offline') 
Then [Length]*24 Else 0 End) As [Projected Offline],
Sum( Case
When [Scheduled Activity] In ('Email 1','Open Time','Special Task','Project','Chat Online') 
Then [Length]*24 Else 0 End) As [Projected Email&Opentime]
From BCOM.WpSummary Group by [Date],[LOB] 
),
-- Create BCOM.CUIC 1 (RAW)
CUIC_RAW AS (
SELECT Staff_RAW.[Employee_ID], CAST([Interval] AS TIME) AS [Time], CAST([Interval] AS DATE) AS [Date], DATEADD(DAY, -1, CAST([Interval] AS DATE)) AS [D-1], ROSTER_RAW.[Shift_type], [AgentAvailTime], [AgentLoggedOnTime] FROM BCOM.CUIC
LEFT JOIN Staff_RAW ON Staff_RAW.[Booking Login ID] = [LoginName]
LEFT JOIN ROSTER_RAW ON ROSTER_RAW.[Date] = CAST([Interval] AS DATE) AND ROSTER_RAW.[Emp ID] = Staff_RAW.[Employee_ID]
),
-- Create BCOM.CUIC 2 (Add: Session Date)
CUIC_RAW2 AS (
SELECT 
CASE WHEN (CUIC_RAW.[Shift_type] <> 'DS' OR CUIC_RAW.[Shift_type] IS NULL) AND ROSTER_RAW.[Shift_type] = 'NS' AND CUIC_RAW.[Time] < '12:00:00' THEN CUIC_RAW.[D-1] ELSE CUIC_RAW.[Date] END AS [Session Date],
CUIC_RAW.[Employee_ID], SUM(CUIC_RAW.[AgentAvailTime]*24*3600) AS [AgentAvailTime(s)], SUM(CUIC_RAW.[AgentLoggedOnTime]*24*3600) AS [CUICLoggedTime(s)]
FROM CUIC_RAW
LEFT JOIN ROSTER_RAW ON ROSTER_RAW.[Date] =  CUIC_RAW.[D-1] AND ROSTER_RAW.[Emp ID] = CUIC_RAW.[Employee_ID]
GROUP BY (CASE WHEN (CUIC_RAW.[Shift_type] <> 'DS' OR CUIC_RAW.[Shift_type] IS NULL) AND ROSTER_RAW.[Shift_type] = 'NS' AND CUIC_RAW.[Time] < '12:00:00' THEN CUIC_RAW.[D-1] ELSE CUIC_RAW.[Date] END),CUIC_RAW.[Employee_ID]
),
-- Create BCOM.CUIC 3
CUIC_RAW3 AS (
SELECT CUIC_RAW2.[Session Date], ROSTER_RAW.[LOB], SUM(CUIC_RAW2.[AgentAvailTime(s)])/3600 AS [AgentAvailTime(H)], SUM(CUIC_RAW2.[CUICLoggedTime(s)])/3600 AS [CUICLoggedTime(H)] FROM CUIC_RAW2
LEFT JOIN ROSTER_RAW ON ROSTER_RAW.[Date] = CUIC_RAW2.[Session Date] AND ROSTER_RAW.[Emp ID] = CUIC_RAW2.[Employee_ID]
GROUP BY CUIC_RAW2.[Session Date], ROSTER_RAW.[LOB]
),
JEOPARDY AS (
SELECT
DailyReq.[Week_num],
DailyReq.[Date],
DailyReq.[LOB],
DailyReq.[Req_Deli],
DailyReq.[Req_Prod],
DailyReq.[Req_Downtime],
--Projected Prod = (Sched + OT + PEGA) * (1 - shrink_Plan Or Roster_Shrink ) * (email + opentime / workplan ) 
ISNULL((  -- Projected Prod = (Sched + OT + PEGA) * 
        (ISNULL(RosterOT.[ScheduleHours(H)], 0) + ISNULL(RosterOT.[OT(H)], 0) + ISNULL(RosterOT.[PEGA(H)], 0)) *
          -- (1 - shrink_Plan Or Roster_Shrink )*
        (1 - (CASE WHEN ISNULL(ISNULL(RosterOT.[SchedLeave(H)], 0) / NULLIF(ISNULL(RosterOT.[ScheduleHours(H)], 0), 0),0) > ISNULL(Shrink.[Ratio], 0) 
                   THEN ISNULL(ISNULL(RosterOT.[SchedLeave(H)], 0) / NULLIF(ISNULL(RosterOT.[ScheduleHours(H)], 0), 0),0) ELSE ISNULL(Shrink.[Ratio], 0) END)) *
          -- (email + opentime / workplan ) 
        (ISNULL(Downtime.[Projected Email&Opentime], 0) / 
         NULLIF((ISNULL(Downtime.[Projected Email&Opentime], 0) + ISNULL(Downtime.[Projected Training], 0) + ISNULL(Downtime.[Projected Offline], 0)), 0 ))), 0
) As [Projected Prod(H)],
--Projected Downtime = Projected Training + Projected Offline
ISNULL(Downtime.[Projected Training],0)+ISNULL(Downtime.[Projected Offline],0) As [Projected Downtime(H)],
-- Act Prod = EPS PROD
ISNULL(Actual.[Act_Prod(H)],0) As [Act_Prod(H)],
-- Act DOWNTIME = EPS DOWNTIME
ISNULL(Actual.[Act_Downtime(H)],0) As [Act_Downtime(H)],
--Prod Hours = Prod Hour form EPS |or| Projected Prod
Case When ISNULL(Actual.[Act_Prod(H)],0) < 5 then
ISNULL((  -- Projected Prod = (Sched + OT + PEGA) * 
        (ISNULL(RosterOT.[ScheduleHours(H)], 0) + ISNULL(RosterOT.[OT(H)], 0) + ISNULL(RosterOT.[PEGA(H)], 0)) *
          -- (1 - shrink_Plan Or Roster_Shrink )*
        (1 - (CASE WHEN ISNULL(ISNULL(RosterOT.[SchedLeave(H)], 0) / NULLIF(ISNULL(RosterOT.[ScheduleHours(H)], 0), 0),0) > ISNULL(Shrink.[Ratio], 0) 
                   THEN ISNULL(ISNULL(RosterOT.[SchedLeave(H)], 0) / NULLIF(ISNULL(RosterOT.[ScheduleHours(H)], 0), 0),0) ELSE ISNULL(Shrink.[Ratio], 0) END)) *
          -- (email + opentime / workplan ) 
        (ISNULL(Downtime.[Projected Email&Opentime], 0) / 
         NULLIF((ISNULL(Downtime.[Projected Email&Opentime], 0) + ISNULL(Downtime.[Projected Training], 0) + ISNULL(Downtime.[Projected Offline], 0)), 0 ))), 0
)
Else ISNULL(Actual.[Act_Prod(H)],0) End AS [Productive(H)],
--Downtime Hours = Downtime from EPS |or| Projected Downtime
Case When ISNULL(Actual.[Act_Downtime(H)],0) < 1 then
ISNULL(Downtime.[Projected Training],0)+ISNULL(Downtime.[Projected Offline],0)
Else ISNULL(Actual.[Act_Downtime(H)],0) End AS [Downtime(H)],
ISNULL(Shrink.[Ratio],0) As [ShrinkPlan],
ISNULL(RosterOT.[SchedLeave(H)],0) As [SchedLeave(H)],
ISNULL(Downtime.[Projected Email&Opentime],0) As [Projected Email&Opentime],
ISNULL(RosterOT.[ScheduleHours(H)],0) As [ScheduleHours(H)],
ISNULL(RosterOT.[PEGA(H)],0) As [SchedPEGA(H)],
ISNULL(RosterOT.[Schedule HC],0) As [Schedule HC],
ISNULL(RosterOT.[OT(H)],0) As [OT(H)],
ISNULL(Downtime.[Projected Training],0) As [Projected Training],
ISNULL(Downtime.[Projected Offline],0) As [Projected Offline],
ISNULL(CUIC_RAW3.[AgentAvailTime(H)],0) As [AgentAvailTime(H)],
ISNULL(CUIC_RAW3.[CUICLoggedTime(H)],0) As [CUICLoggedTime(H)],
ISNULL(RosterOT.[IO_Standard(H)],0) As [IO_Standard(H)],
ISNULL(RosterOT.[IO_Standard_ExcluBreak(H)],0) As [IO_Standard_ExcluBreak(H)],
ISNULL(RosterOT.[SchedUPL(H)],0) As [SchedUPL(H)]
FROM DailyReq
Left Join Downtime On DailyReq.[Date] = Downtime.[Date] And DailyReq.[LOB] = Downtime.[LOB]
Left Join Shrink On DailyReq.[Week_num] = Shrink.[Week] And DailyReq.[LOB] = Shrink.[LOB]
Left Join RosterOT On DailyReq.[Date] = RosterOT.[Date] And DailyReq.[LOB] = RosterOT.[LOB]
Left Join Actual On DailyReq.[Date] = Actual.[Date] And DailyReq.[LOB] = Actual.[LOB]
Left Join CUIC_RAW3 On DailyReq.[Date] = CUIC_RAW3.[Session Date] And DailyReq.[LOB] = CUIC_RAW3.[LOB]
)
SELECT * FROM JEOPARDY WHERE [Date] >= '2026-01-01'
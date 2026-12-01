CREATE OR ALTER PROCEDURE BCOM.Refresh_EEAAO_Data
AS
BEGIN
    SET NOCOUNT ON;
	PRINT 'Starting procedure BCOM.Refresh_EEAAO_Data.';
    PRINT 'Truncating table BCOM.EEAAO...';
    TRUNCATE TABLE BCOM.EEAAO; --Clear EEAAO
	PRINT 'Table BCOM.EEAAO truncated successfully. And start run EEAAO scrip';
/*                                                           
----------------------------------------------------------------------------------------------------------------------------------
--                                       |                                       |                                              --
--                                       |            IMPORT CODE HERE           |                                              --
--                                       V                                       V                                              --
----------------------------------------------------------------------------------------------------------------------------------
*/



    WITH
    -- Create GLB.OT_RAMCO 1 (RAW)
    OTRAMCO_RAW AS (  --Setup OTRamco
    SELECT 
    [Date], [employee_code] AS [EID], 
    SUM(CASE WHEN [OT Type] IN ('OT1.0X','OT1.5X','OT2.0X','OT2.1X','OT2.5X','OT2.7X') THEN [Hours]*3600 ELSE 0 END) AS [OT_Ramco(s)],
    SUM(CASE WHEN [OT Type] IN ('OT3.0X','OT3.9X','OT4.0X') THEN [Hours]*3600 ELSE 0 END) AS [PH_Ramco(s)],
    SUM(CASE WHEN [OT Type] = 'NSA' THEN [Hours]*3600 ELSE 0 END) AS [NSA_Ramco(s)]
    FROM GLB.OT_RAMCO
    WHERE [Status] In ('Pending','Authorized') AND [Hours] > 0
    GROUP BY [Date], [employee_code]
    ),
    -- Create GLB.RAMCO 1 (RAW)
    RAMCO_RAW AS ( 
    SELECT [EID], [Date], [Code] AS [Ramco_Code], 
    CASE WHEN [Code] in ('PH','PO','PR','PI','POWH','HAL','HLWP','HSL') THEN 'WORK' WHEN [Code] IS NULL THEN NULL ELSE 'OFF' END AS [Ramco_Define] 
    FROM GLB.RAMCO 
    ),
    -- Create RAMCO Pre1 (RAW)
    RAMCO_RAW_Pre1 As (
    SELECT [EID], [Date], [Code] AS [Ramco_Code_Pre1], 
    CASE WHEN [Code] in ('PH','PO','PR','PI','POWH','HAL','HLWP','HSL') THEN 'WORK' WHEN [Code] IS NULL THEN NULL ELSE 'OFF' END AS [Ramco_Define_Pre1] 
    FROM GLB.RAMCO
    ),
    -- Create BCOM.RegisteredOT (RAW)
    RegisteredOT_RAW AS (
    SELECT [Date], [Emp ID], [OT]*3600 AS [OT_Registered(s)], [Type] AS [OT_Registered_Type] FROM BCOM.RegisteredOT
    ),
    -- Create RAMCO Pre2 (RAW)
    RAMCO_RAW_Pre2 As (
    SELECT [EID], [Date], [Code] AS [Ramco_Code_Pre2], 
    CASE WHEN [Code] in ('PH','PO','PR','PI','POWH','HAL','HLWP','HSL') THEN 'WORK' WHEN [Code] IS NULL THEN NULL ELSE 'OFF' END AS [Ramco_Define_Pre2] 
    FROM GLB.RAMCO
    ),
    -- Create RAMCO Pre3 (RAW)
    RAMCO_RAW_Pre3 As (
    SELECT [EID], [Date], [Code] AS [Ramco_Code_Pre3], 
    CASE WHEN [Code] in ('PH','PO','PR','PI','POWH','HAL','HLWP','HSL') THEN 'WORK' WHEN [Code] IS NULL THEN NULL ELSE 'OFF' END AS [Ramco_Define_Pre3] 
    FROM GLB.RAMCO
    ),
    -- Create RAMCO Pre4 (RAW)
    RAMCO_RAW_Pre4 As (
    SELECT [EID], [Date], [Code] AS [Ramco_Code_Pre4], 
    CASE WHEN [Code] in ('PH','PO','PR','PI','POWH','HAL','HLWP','HSL') THEN 'WORK' WHEN [Code] IS NULL THEN NULL ELSE 'OFF' END AS [Ramco_Define_Pre4] 
    FROM GLB.RAMCO
    ),
    -- Create RAMCO Pre5 (RAW)
    RAMCO_RAW_Pre5 As (
    SELECT [EID], [Date], [Code] AS [Ramco_Code_Pre5], 
    CASE WHEN [Code] in ('PH','PO','PR','PI','POWH','HAL','HLWP','HSL') THEN 'WORK' WHEN [Code] IS NULL THEN NULL ELSE 'OFF' END AS [Ramco_Define_Pre5] 
    FROM GLB.RAMCO
    ),
    -- Create RAMCO Pre6 (RAW)
    RAMCO_RAW_Pre6 As (
    SELECT [EID], [Date], [Code] AS [Ramco_Code_Pre6], 
    CASE WHEN [Code] in ('PH','PO','PR','PI','POWH','HAL','HLWP','HSL') THEN 'WORK' WHEN [Code] IS NULL THEN NULL ELSE 'OFF' END AS [Ramco_Define_Pre6] 
    FROM GLB.RAMCO
    ),
    -- Create GLB.PremHdays 1 (RAW)
    PremHday_RAW AS ( SELECT [Date],[Holiday] FROM GLB.PremHdays 
    ),
    -- Create BCOM.SCHEDULE
    ROSTER_RAW AS ( SELECT [Shift], [Shift_type], [Original_Shift], [LOB], [week_shift], [week_off], [TL_ID], [TL_Name], [OM_ID], [OM_Name], [DPE_ID], [DPE_Name], [Site],
                           [Emp ID], [Emp_Name], [Wave], [Booking Login ID], [TED Name], [cnx_email], [Booking Email], [CUIC Name], [PST_Start_Date], [Production_Start_Date], [Date], [Tenure], 
                           [Tenure days], [Week_num], [Shift_definition], [YEAR], [MONTH], [Week_day], [Termination/Transfer], [LOB Group], [ScheduleSeconds(s)], [Work Type] 
                    FROM BCOM.Schedule WHERE [Date] >= '2024-01-01'
    ),
    -- Create Schedule(n-1) 1 (RAW)
    ROSTER_Pre1_RAW AS ( SELECT [Emp ID], [Date] AS [Date-1], [Shift], [LOB], [TL_Name], [week_shift], [Shift_type], [week_off], [OM_Name], [DPE_Name], [Work Type] FROM BCOM.Schedule WHERE [Date] >= '2024-01-01'
    ),
    -- Create BCOM.LTTransfers 1 (RAW)
    TRANSFER_RAW AS (      
    SELECT [EID], [LWD], [Remarks] FROM BCOM.LTTransfers WHERE [LWD] >= '2023-01-01'
    ),
    -- Create BCOM.ExceptionReq 1 (RAW)
    ExceptionReq_RAW AS (
    SELECT [Date (MM/DD/YYYY)] AS [Date], [Emp ID], SUM([Exception request (Minute)]*60) AS [Req_Second] FROM BCOM.ExceptionReq
    WHERE [OM] = 'Approve' 
    GROUP BY [Date (MM/DD/YYYY)],[Emp ID] 
    ),
    -- Create GLB.Termination 1 (RAW)
    TERMINATION_RAW AS (   
    SELECT [EMPLOYEE_ID], [LWD], [Termination Reason] 
    FROM GLB.Termination 
    WHERE [Client Name ( Process )] = 'Bookingcom' And [JOB_ROLE] = 'Agent' And [COUNTRY] = 'Vietnam' And [LWD] >= '2023-01-01'
    ),
    -- Create GLB.Resignation 1 (RAW)
    RESIGNATION_RAW AS (   
    SELECT [Employee ID], [Proposed Termination Date], [Resignation Primary Reason] 
    FROM GLB.Resignation 
    WHERE [MSA Client] = 'Bookingcom' And [Job Family] = 'Contact Center' And [Country] = 'Vietnam' And [Proposed Termination Date] >= '2023-01-01'
    ),
    -- Create BCOM.EPS 1 (RAW)
    EPS_RAW AS ( 
    SELECT [Username], [Session Login], [Session Logout], [Session Time], [BPE Code], [Total Time], [SessionLogin_VN], CAST([SessionLogin_VN] AS DATE) AS [Date_Login_VN], DATEADD(DAY, -1, CAST([SessionLogin_VN] AS DATE)) AS [PreviousDate_Login_VN], CAST([SessionLogin_VN] AS TIME) AS [Time_Login_VN], [SessionLogout_VN], CAST([SessionLogout_VN] AS DATE) AS [Date_Logout_VN], CAST([SessionLogout_VN] AS TIME) AS [Time_Logout_VN], [NightTime], [DayTime], [Night_BPE], [Day_BPE] FROM BCOM.EPS 
    ),
    -- Create BCOM.Staff 1 (RAW)
    Staff_RAW AS ( 
    SELECT [Employee_ID], [Wave #], [Role], [Booking Login ID], [Language Start Date], [TED Name], [CUIC Name], [EnterpriseName], [Hire_Date], [PST_Start_Date], [Production_Start_Date], [Designation], [cnx_email], [Booking Email], [Full name], [IEX], [serial_number], [BKN_ID], [Extension Number] FROM BCOM.Staff 
    UniON ALL
    SELECT [Employee_ID], [Wave #], [Role], [Booking Login ID], [Language Start Date], [TED Name], [CUIC Name], [EnterpriseName], [Hire_Date], [PST_Start_Date], [Production_Start_Date], [Designation], [cnx_email], [Booking Email], [Full name], [IEX], [serial_number], [BKN_ID], [Extension Number] FROM BCOM.JKT_Staff
    UniON ALL
    SELECT [Employee_ID], [Wave #], [Role], [Booking Login ID], [Language Start Date], [TED Name], [CUIC Name], [EnterpriseName], [Hire_Date], [PST_Start_Date], [Production_Start_Date], [Designation], [cnx_email], [Booking Email], [Full name], [IEX], [serial_number], [BKN_ID], [Extension Number] FROM BCOM.KUL_Staff
    ),
    -- Create TL,OM,DPE 1 (RAW)
    TL_RAW AS (
    SELECT [Employee_ID],[TED Name] AS [TL_Name] FROM BCOM.Staff
    UniON ALL
    SELECT [Employee_ID],[TED Name] AS [TL_Name] FROM BCOM.JKT_Staff
    UniON ALL
    SELECT [Employee_ID],[TED Name] AS [TL_Name] FROM BCOM.KUL_Staff
    ),
    OM_RAW AS (
    SELECT [Employee_ID],[TED Name] AS [OM_Name] FROM BCOM.Staff
    UniON ALL
    SELECT [Employee_ID],[TED Name] AS [OM_Name] FROM BCOM.JKT_Staff
    UniON ALL
    SELECT [Employee_ID],[TED Name] AS [OM_Name] FROM BCOM.KUL_Staff
    ),
    DPE_RAW AS (
    SELECT [Employee_ID],[TED Name] AS [DPE_Name] FROM BCOM.Staff
    UniON ALL
    SELECT [Employee_ID],[TED Name] AS [DPE_Name] FROM BCOM.JKT_Staff
    UniON ALL
    SELECT [Employee_ID],[TED Name] AS [DPE_Name] FROM BCOM.KUL_Staff
    ),
    -- Create BCOM.LogoutCount 1 (RAW)
    LogoutCount_RAW AS (
    SELECT [Aggregation] AS [TED_Name], [TimeDimension] AS [Date], SUM([KPI Value Formatted]) AS [Logout_Count] FROM BCOM.LogoutCount GROUP BY [Aggregation], [TimeDimension]
    ),
    -- Create BCOM.PSAT 1 (RAW)
    PSAT_RAW AS (
    SELECT 
    [Sorted By Dimension] AS [Date], Staff_RAW.[Employee_ID], [Staff Name] AS [Staff], '' AS [Team], [Survey Id], [Hotel Id] AS [Reservation], [Channel], 
    [Agent understood my question], [Agent did everything possible to help me], [Final Topics] AS [Topic of the first Ticket], [Language], 'PSAT' AS [CSAT/PSAT]
    From BCOM.PSAT
    LEFT JOIN Staff_RAW ON [Staff Name] = Staff_RAW.[TED Name]
    ),
    -- Create BCOM.EPS 2 (Add: Shift)
    EPS_RAW2 AS ( 
    SELECT 
    ROSTER_RAW.[Shift], ROSTER_RAW.[Shift_type], Staff_RAW.[Employee_ID], EPS_RAW.[Username], EPS_RAW.[Session Login], EPS_RAW.[Session Logout], EPS_RAW.[Session Time], EPS_RAW.[BPE Code], EPS_RAW.[Total Time], EPS_RAW.[SessionLogin_VN], EPS_RAW.[Date_Login_VN], 
    EPS_RAW.[PreviousDate_Login_VN], EPS_RAW.[Time_Login_VN], EPS_RAW.[SessionLogout_VN], EPS_RAW.[Date_Logout_VN], EPS_RAW.[Time_Logout_VN], EPS_RAW.[NightTime], EPS_RAW.[DayTime], EPS_RAW.[Night_BPE], EPS_RAW.[Day_BPE] 
    FROM EPS_RAW
    LEFT JOIN Staff_RAW ON EPS_RAW.[Username] = Staff_RAW.[Booking Login ID] 
    LEFT JOIN ROSTER_RAW ON Staff_RAW.[Employee_ID] = ROSTER_RAW.[Emp ID] And EPS_RAW.[Date_Login_VN] = ROSTER_RAW.[Date] 
    ),
    -- Create BCOM.EPS 3 (Add: Final Date)
    EPS_RAW3 AS (
    SELECT
    EPS_RAW2.[Shift], EPS_RAW2.[Shift_type], ROSTER_RAW.[Shift] AS [Shift-1], ROSTER_RAW.[Shift_type] AS [Shifttype-1],
    --Set final date---------------------------------------
    CASE 
    WHEN (EPS_RAW2.[Shift_type] IS NULL OR EPS_RAW2.[Shift_type] <> 'DS') -- Today shift type not Null and <> DS
    AND ROSTER_RAW.[Shift_type] = 'NS' -- Yesterday is NS
    AND EPS_RAW2.[Time_Login_VN] < '12:00:00' -- Get all record < 12H to yesterday session
    THEN EPS_RAW2.[PreviousDate_Login_VN] 
    WHEN ROSTER_RAW.[Shift] In ('1100-2000', '1200-2100', '1300-2200', '1400-2300') -- Yesterday Shift in...
    AND ISNULL(RegisteredOT_RAW.[OT_Registered(s)],0) > 0 -- and agent also do OT
    AND EPS_RAW2.[Time_Login_VN] < '5:00:00' -- Get all record < 5h to yesterday session
    THEN EPS_RAW2.[PreviousDate_Login_VN] 
    ELSE EPS_RAW2.[Date_Login_VN] END AS [Date],
    --------------------------------------------------------
    EPS_RAW2.[Employee_ID], EPS_RAW2.[Username], EPS_RAW2.[Session Login], EPS_RAW2.[Session Logout], EPS_RAW2.[Session Time], EPS_RAW2.[BPE Code], 
    EPS_RAW2.[Total Time], EPS_RAW2.[SessionLogin_VN], EPS_RAW2.[Date_Login_VN], EPS_RAW2.[PreviousDate_Login_VN], EPS_RAW2.[Time_Login_VN], EPS_RAW2.[SessionLogout_VN], 
    EPS_RAW2.[Date_Logout_VN], EPS_RAW2.[Time_Logout_VN], EPS_RAW2.[NightTime], EPS_RAW2.[DayTime], EPS_RAW2.[Night_BPE], EPS_RAW2.[Day_BPE] 
    FROM EPS_RAW2
    LEFT JOIN ROSTER_RAW ON EPS_RAW2.[Employee_ID] = ROSTER_RAW.[Emp ID] And EPS_RAW2.[PreviousDate_Login_VN] = ROSTER_RAW.[Date]
    LEFT JOIN RegisteredOT_RAW ON EPS_RAW2.[Employee_ID] = RegisteredOT_RAW.[Emp ID] AND EPS_RAW2.[PreviousDate_Login_VN] = RegisteredOT_RAW.[Date]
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
    -- Create BCOM.PSAT 2 (Add: Ready to merge with CSAT)
    PSAT_RAW2 AS (
    SELECT 
    PSAT_RAW.[Date], PSAT_RAW.[Employee_ID], PSAT_RAW.[Staff], PSAT_RAW.[Team], PSAT_RAW.[Survey Id], PSAT_RAW.[Reservation], PSAT_RAW.[Channel], 'Agent understood my question' AS [Type], 
    PSAT_RAW.[Topic of the first Ticket], PSAT_RAW.[Language], PSAT_RAW.[Agent understood my question] AS [Csat 2.0 Score], PSAT_RAW.[CSAT/PSAT] 
    FROM PSAT_RAW
    UNION ALL
    SELECT 
    PSAT_RAW.[Date], PSAT_RAW.[Employee_ID], PSAT_RAW.[Staff], PSAT_RAW.[Team], PSAT_RAW.[Survey Id], PSAT_RAW.[Reservation], PSAT_RAW.[Channel], 'Agent did everything possible to help me' AS [Type], 
    PSAT_RAW.[Topic of the first Ticket], PSAT_RAW.[Language], PSAT_RAW.[Agent did everything possible to help me] AS [Csat 2.0 Score], PSAT_RAW.[CSAT/PSAT] 
    FROM PSAT_RAW
    ),
    -- Create BCOM.CSAT 1 (RAW)
    CSAT_RAW AS (
    SELECT 
    [Sort by Dimension] AS [Date], Staff_RAW.[Employee_ID], [Staff], [Team], [Survey Id], [Reservation], [Channel], [Type], [Topic of the first Ticket], [Language], [Csat 2.0 Score], 'CSAT' as [CSAT/PSAT] 
    FROM BCOM.CSAT_RS
    LEFT JOIN Staff_RAW ON [Staff] = Staff_RAW.[TED Name] 
    UNION ALL
    SELECT 
    [Sort by Dimension] AS [Date], Staff_RAW.[Employee_ID], [Staff], [Team], [Survey Id], [Reservation], [Channel], [Type], [Topic of the first Ticket], [Language], [Csat 2.0 Score], 'CSAT' as [CSAT/PSAT] 
    FROM BCOM.CSAT_TP
    LEFT JOIN Staff_RAW ON [Staff] = Staff_RAW.[TED Name]
    ),
    -- Create BCOM.CSAT_CMB 1 (RAW)
    CSAT_CMB_RAW AS (
    SELECT 
    PSAT_RAW2.[Date], PSAT_RAW2.[Employee_ID], PSAT_RAW2.[Staff], PSAT_RAW2.[Team], PSAT_RAW2.[Survey Id], PSAT_RAW2.[Reservation], 
    PSAT_RAW2.[Channel], PSAT_RAW2.[Type], PSAT_RAW2.[Topic of the first Ticket], PSAT_RAW2.[Language], PSAT_RAW2.[Csat 2.0 Score], PSAT_RAW2.[CSAT/PSAT] 
    FROM PSAT_RAW2
    UNION ALL
    SELECT 
    CSAT_RAW.[Date], CSAT_RAW.[Employee_ID], CSAT_RAW.[Staff], CSAT_RAW.[Team], CSAT_RAW.[Survey Id], CSAT_RAW.[Reservation], 
    CSAT_RAW.[Channel], CSAT_RAW.[Type], CSAT_RAW.[Topic of the first Ticket], 
    CSAT_RAW.[Language], CSAT_RAW.[Csat 2.0 Score], CSAT_RAW.[CSAT/PSAT] 
    FROM CSAT_RAW
    ),
    -- Create BCOM.CSAT_CMB 2 (Add: Group by score)
    CSAT_CMB_RAW2 AS (
    SELECT 
    CSAT_CMB_RAW.[Date], CSAT_CMB_RAW.[Employee_ID],
    /*Set up Phone_CSAT_TP*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] = 'phone' AND [Type] = 'touchpoint'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END) 
    ELSE 0 END) as [Phone_CSAT_TP],
    /*Set up Phone_Survey_TP*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] = 'phone' AND [Type] = 'touchpoint'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END)  
    ELSE 0 END) AS [Phone_Survey_TP],
    /*Set up NonPhone_CSAT_TP*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] <> 'phone' AND [Type] = 'touchpoint'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END) 
    ELSE 0 END) as [NonPhone_CSAT_TP],
    /*Set up NonPhone_Survey_TP*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] <> 'phone' AND [Type] = 'touchpoint'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END)  
    ELSE 0 END) AS [NonPhone_Survey_TP],
    /*Set up Phone_CSAT_RS*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] = 'phone' AND [Type] = 'resolution'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END) 
    ELSE 0 END) as [Phone_CSAT_RS],
    /*Set up Phone_Survey_RS*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] = 'phone' AND [Type] = 'resolution'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END)  
    ELSE 0 END) AS [Phone_Survey_RS],
    /*Set up NonPhone_CSAT_RS*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] <> 'phone' AND [Type] = 'resolution'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END) 
    ELSE 0 END) as [NonPhone_CSAT_RS],
    /*Set up NonPhone_Survey_RS*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] <> 'phone' AND [Type] = 'resolution'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END)  
    ELSE 0 END) AS [NonPhone_Survey_RS],
    /*Set up Phone_CSAT*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] = 'phone'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END) 
    ELSE 0 END) as [Phone_CSAT],
    /*Set up Phone_Survey*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] = 'phone'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END)  
    ELSE 0 END) AS [Phone_Survey],
    /*Set up LC_CSAT*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] = 'live chat'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END) 
    ELSE 0 END) as [LC_CSAT],
    /*Set up LC_Survey*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] = 'live chat'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END)  
    ELSE 0 END) AS [LC_Survey],
    /*Set up NonPhone_CSAT*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] <> 'phone'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END) 
    ELSE 0 END) as [NonPhone_CSAT],
    /*Set up NonPhone_Survey*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND [Channel] <> 'phone'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END)  
    ELSE 0 END) AS [NonPhone_Survey],
    /*Set up Csat_Score*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT'
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END) 
    ELSE 0 END) AS [Csat Score],
    /*Set up Csat_Survey*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' 
    THEN (CASE WHEN (ROSTER_RAW.[LOB] <> 'VICSG' OR ROSTER_RAW.[LOB] IS NULL) THEN 1 
               ELSE (Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1 ELSE 0 END) 
          END)  
    ELSE 0 END) AS [Csat Survey],
    /*Set up Csat_Score(UB)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND CSAT_CMB_RAW.[Type] <> 'touchpoint'
    THEN (CASE WHEN ROSTER_RAW.[LOB] = 'NL' AND CSAT_CMB_RAW.[Language] = 'Dutch' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'PT' AND CSAT_CMB_RAW.[Language] In ('Portuguese','Portuguese (Brazil)') THEN 1
               WHEN ROSTER_RAW.[LOB] = 'IT' AND CSAT_CMB_RAW.[Language] = 'Italian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'FR' AND CSAT_CMB_RAW.[Language] = 'French' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'NO' AND CSAT_CMB_RAW.[Language] = 'Norwegian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'TR' AND CSAT_CMB_RAW.[Language] = 'Turkish' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'DE' AND CSAT_CMB_RAW.[Language] = 'German' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'DA' AND CSAT_CMB_RAW.[Language] = 'Danish' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'RO' AND CSAT_CMB_RAW.[Language] = 'Romanian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'PL' AND CSAT_CMB_RAW.[Language] = 'Polish' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'CS' AND CSAT_CMB_RAW.[Language] = 'Czech' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'KO' AND CSAT_CMB_RAW.[Language] = 'Korean' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'ZH' AND CSAT_CMB_RAW.[Language] = 'Chinese' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'XT4' AND CSAT_CMB_RAW.[Language] = 'Chinese (traditional)' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'HU' AND CSAT_CMB_RAW.[Language] = 'Hungarian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'HE4' AND CSAT_CMB_RAW.[Language] = 'Hebrew' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'ID4' AND CSAT_CMB_RAW.[Language] = 'Indonesian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'RU' AND CSAT_CMB_RAW.[Language] = 'Russian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'EL' AND CSAT_CMB_RAW.[Language] = 'Greek' THEN 1
		       WHEN ROSTER_RAW.[LOB] = 'BG' AND CSAT_CMB_RAW.[Language] = 'Bulgarian' THEN 1
		       WHEN ROSTER_RAW.[LOB] = 'VI TRA' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'ES' AND CSAT_CMB_RAW.[Language] = 'Spanish' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'SV' AND CSAT_CMB_RAW.[Language] = 'Swedish' THEN 1
               ELSE 0 
          END) 
    ELSE 0 END) AS [Csat Score(UB)],
    /*Set up Csat_survey(UB)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND CSAT_CMB_RAW.[Type] <> 'touchpoint'
    THEN (CASE WHEN ROSTER_RAW.[LOB] = 'NL' AND CSAT_CMB_RAW.[Language] = 'Dutch' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'PT' AND CSAT_CMB_RAW.[Language] In ('Portuguese','Portuguese (Brazil)') THEN 1
               WHEN ROSTER_RAW.[LOB] = 'IT' AND CSAT_CMB_RAW.[Language] = 'Italian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'FR' AND CSAT_CMB_RAW.[Language] = 'French' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'NO' AND CSAT_CMB_RAW.[Language] = 'Norwegian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'TR' AND CSAT_CMB_RAW.[Language] = 'Turkish' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'DE' AND CSAT_CMB_RAW.[Language] = 'German' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'DA' AND CSAT_CMB_RAW.[Language] = 'Danish' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'RO' AND CSAT_CMB_RAW.[Language] = 'Romanian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'PL' AND CSAT_CMB_RAW.[Language] = 'Polish' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'CS' AND CSAT_CMB_RAW.[Language] = 'Czech' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'KO' AND CSAT_CMB_RAW.[Language] = 'Korean' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'ZH' AND CSAT_CMB_RAW.[Language] = 'Chinese' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'XT4' AND CSAT_CMB_RAW.[Language] = 'Chinese (traditional)' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'HU' AND CSAT_CMB_RAW.[Language] = 'Hungarian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'HE4' AND CSAT_CMB_RAW.[Language] = 'Hebrew' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'ID4' AND CSAT_CMB_RAW.[Language] = 'Indonesian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'RU' AND CSAT_CMB_RAW.[Language] = 'Russian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'EL' AND CSAT_CMB_RAW.[Language] = 'Greek' THEN 1
		       WHEN ROSTER_RAW.[LOB] = 'BG' AND CSAT_CMB_RAW.[Language] = 'Bulgarian' THEN 1
		       WHEN ROSTER_RAW.[LOB] = 'VI TRA' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'ES' AND CSAT_CMB_RAW.[Language] = 'Spanish' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'SV' AND CSAT_CMB_RAW.[Language] = 'Swedish' THEN 1
               ELSE 0 
          END) 
    ELSE 0 END) AS [Csat Survey(UB)],
    /*Set up Csat_Score(EN)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[Type] <> 'touchpoint' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND CSAT_CMB_RAW.[Language] = 'English (Great Britain)' THEN 1
    ELSE 0 END) AS [Csat Score(EN)],
    /*Set up Csat_survey(EN)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[Type] <> 'touchpoint' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND CSAT_CMB_RAW.[Language] = 'English (Great Britain)' THEN 1
    ELSE 0 END) AS [Csat Survey(EN)],
    /*Set up Csat_Score(XU)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[Type] <> 'touchpoint' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND CSAT_CMB_RAW.[Language] In ('English (American)', 'English-American') THEN 1
    ELSE 0 END) AS [Csat Score(XU)],
    /*Set up Csat_survey(XU)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[Type] <> 'touchpoint' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND CSAT_CMB_RAW.[Language] In ('English (American)', 'English-American') THEN 1
    ELSE 0 END) AS [Csat Survey(XU)],
    /*Set up Csat_Score(VI-CSG)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[Type] <> 'touchpoint' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' 
    THEN (CASE WHEN ROSTER_RAW.[LOB] = 'VICSG' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1
               ELSE 0 
          END) 
    ELSE 0 END) AS [Csat Score(VI-CSG)],
    /*Set up Csat_survey(VI-CSG)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[Type] <> 'touchpoint' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' 
    THEN (CASE WHEN ROSTER_RAW.[LOB] = 'VICSG' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1
               ELSE 0 
          END) 
    ELSE 0 END) AS [Csat Survey(VI-CSG)],
    /*Set up Csat_Score(VI-CSG Phone)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[Type] <> 'touchpoint' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND CSAT_CMB_RAW.[Channel] = 'phone'
    THEN (CASE WHEN ROSTER_RAW.[LOB] = 'VICSG' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1
               ELSE 0 
          END) 
    ELSE 0 END) AS [Csat Score(VI-CSG Phone)],
    /*Set up Csat_survey(VI-CSG Phone)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[Type] <> 'touchpoint' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND CSAT_CMB_RAW.[Channel] = 'phone' 
    THEN (CASE WHEN ROSTER_RAW.[LOB] = 'VICSG' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1
               ELSE 0 
          END) 
    ELSE 0 END) AS [Csat Survey(VI-CSG Phone)],
    /*Set up Csat_Score(VI-CSG NonPhone)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[Type] <> 'touchpoint' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND CSAT_CMB_RAW.[Channel] <> 'phone'
    THEN (CASE WHEN ROSTER_RAW.[LOB] = 'VICSG' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1
               ELSE 0 
          END) 
    ELSE 0 END) AS [Csat Score(VI-CSG NonPhone)],
    /*Set up Csat_survey(VI-CSG NonPhone)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[Type] <> 'touchpoint' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' AND CSAT_CMB_RAW.[Channel] <> 'phone' 
    THEN (CASE WHEN ROSTER_RAW.[LOB] = 'VICSG' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1
               ELSE 0 
          END) 
    ELSE 0 END) AS [Csat Survey(VI-CSG NonPhone)],
    /*Set up Psat_survey VIPhone*/
    SUM(Case When CSAT_CMB_RAW.[Csat 2.0 Score] <> 'No Answer' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' AND CSAT_CMB_RAW.[Channel] = 'phone' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' then 1 Else 0 End) AS [Psat_survey_VIPhone],
    /*Set up Psat_Score VIPhone*/
    SUM(Case When CSAT_CMB_RAW.[Csat 2.0 Score] in ('Very Satisfied','Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' AND CSAT_CMB_RAW.[Channel] = 'phone' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' then 1 Else 0 End) AS [Psat_Score_VIPhone],
    /*Set up Psat_survey VINonPhone*/
    SUM(Case When CSAT_CMB_RAW.[Csat 2.0 Score] <> 'No Answer' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' AND CSAT_CMB_RAW.[Channel] <> 'phone' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' then 1 Else 0 End) AS [Psat_survey_VINonPhone],
    /*Set up Psat_Score VINonPhone*/
    SUM(Case When CSAT_CMB_RAW.[Csat 2.0 Score] in ('Very Satisfied','Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' AND CSAT_CMB_RAW.[Channel] <> 'phone' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' then 1 Else 0 End) AS [Psat_Score_VINonPhone],
    /*Set up Psat_survey(UB)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] <> 'No Answer' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' 
    THEN (CASE WHEN ROSTER_RAW.[LOB] = 'FR CSP' AND CSAT_CMB_RAW.[Language] = 'French' THEN 1
		       WHEN ROSTER_RAW.[LOB] = 'ES CSP' AND CSAT_CMB_RAW.[Language] = 'Spanish' THEN 1
		       WHEN ROSTER_RAW.[LOB] = 'IT CSP' AND CSAT_CMB_RAW.[Language] = 'Italian' THEN 1
		       WHEN ROSTER_RAW.[LOB] = 'DE CSP' AND CSAT_CMB_RAW.[Language] = 'German' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'VI TRA CSP' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'ZH CSP' AND CSAT_CMB_RAW.[Language] = 'Chinese' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'PT CSP' AND CSAT_CMB_RAW.[Language] In ('Portuguese','Portuguese (Brazil)') THEN 1
               WHEN ROSTER_RAW.[LOB] = 'NO CSP' AND CSAT_CMB_RAW.[Language] = 'Norwegian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'HR CSP' AND CSAT_CMB_RAW.[Language] = 'Croatian' THEN 1
		       ELSE 0 
	      END)
    ELSE 0 END) AS [Psat_survey(UB)],
    /*Set up Psat_Score(UB)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] in ('Very Satisfied','Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT'
    THEN (CASE WHEN ROSTER_RAW.[LOB] = 'FR CSP' AND CSAT_CMB_RAW.[Language] = 'French' THEN 1
		       WHEN ROSTER_RAW.[LOB] = 'ES CSP' AND CSAT_CMB_RAW.[Language] = 'Spanish' THEN 1
		       WHEN ROSTER_RAW.[LOB] = 'IT CSP' AND CSAT_CMB_RAW.[Language] = 'Italian' THEN 1
		       WHEN ROSTER_RAW.[LOB] = 'DE CSP' AND CSAT_CMB_RAW.[Language] = 'German' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'VI TRA CSP' AND CSAT_CMB_RAW.[Language] = 'Vietnamese' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'ZH CSP' AND CSAT_CMB_RAW.[Language] = 'Chinese' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'PT CSP' AND CSAT_CMB_RAW.[Language] In ('Portuguese','Portuguese (Brazil)') THEN 1
               WHEN ROSTER_RAW.[LOB] = 'NO CSP' AND CSAT_CMB_RAW.[Language] = 'Norwegian' THEN 1
               WHEN ROSTER_RAW.[LOB] = 'HR CSP' AND CSAT_CMB_RAW.[Language] = 'Croatian' THEN 1
		       ELSE 0 
	      END)
    ELSE 0 END) AS [Psat_Score(UB)],
    /*Set up Psat_Score(EN)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' AND CSAT_CMB_RAW.[Language] IN ('English (Great Britain)', 'English (American)', 'English-American') THEN 1
    ELSE 0 END) AS [Psat Score(EN)],
    /*Set up Psat_survey(EN)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' AND CSAT_CMB_RAW.[Language] IN ('English (Great Britain)', 'English (American)', 'English-American') THEN 1
    ELSE 0 END) AS [Psat Survey(EN)],
    /*Set up Psat_Score(EN Phone)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' AND CSAT_CMB_RAW.[Channel] = 'phone' AND CSAT_CMB_RAW.[Language] IN ('English (Great Britain)', 'English (American)', 'English-American') THEN 1
    ELSE 0 END) AS [Psat Score(EN Phone)],
    /*Set up Psat_survey(EN Phone)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' AND CSAT_CMB_RAW.[Channel] = 'phone' AND CSAT_CMB_RAW.[Language] IN ('English (Great Britain)', 'English (American)', 'English-American') THEN 1
    ELSE 0 END) AS [Psat Survey(EN Phone)],
    /*Set up Psat_Score(EN NonPhone)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' AND CSAT_CMB_RAW.[Channel] <> 'phone' AND CSAT_CMB_RAW.[Language] IN ('English (Great Britain)', 'English (American)', 'English-American') THEN 1
    ELSE 0 END) AS [Psat Score(EN NonPhone)],
    /*Set up Psat_survey(EN NonPhone)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' AND CSAT_CMB_RAW.[Channel] <> 'phone' AND CSAT_CMB_RAW.[Language] IN ('English (Great Britain)', 'English (American)', 'English-American') THEN 1
    ELSE 0 END) AS [Psat Survey(EN NonPhone)],
    /*Set up Csat_Score(VI-CSG Overall)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Very Satisfied') AND CSAT_CMB_RAW.[Type] <> 'touchpoint' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' 
    THEN (CASE WHEN ROSTER_RAW.[LOB] = 'VICSG' THEN 1 ELSE 0 END) 
    ELSE 0 END) AS [Csat Score(VI-CSG Overall)],
    /*Set up Csat_survey(VI-CSG Overall)*/
    SUM(CASE WHEN CSAT_CMB_RAW.[Csat 2.0 Score] IN ('Satisfied','Dissatisfied','Very Satisfied','Very Dissatisfied') AND CSAT_CMB_RAW.[Type] <> 'touchpoint' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'CSAT' 
    THEN (CASE WHEN ROSTER_RAW.[LOB] = 'VICSG' THEN 1 ELSE 0 END) 
    ELSE 0 END) AS [Csat Survey(VI-CSG Overall)],
    /*Set up Psat_survey*/
    SUM(Case When CSAT_CMB_RAW.[Csat 2.0 Score] <> 'No Answer' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' then 1 Else 0 End) AS [Psat_survey],
    /*Set up Psat_Score*/
    SUM(Case When CSAT_CMB_RAW.[Csat 2.0 Score] in ('Very Satisfied','Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' then 1 Else 0 End) AS [Psat_Score],
    /*Set up Psat_survey(VN)*/
    SUM(Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' then (
    Case When CSAT_CMB_RAW.[Csat 2.0 Score] <> 'No Answer' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' then 1 Else 0 End 
    ) Else 0 End) AS [Psat_survey(VN)],
    /*Set up Psat_Score(VN)*/
    SUM(Case when CSAT_CMB_RAW.[Language] = 'Vietnamese' then (
    Case When CSAT_CMB_RAW.[Csat 2.0 Score] in ('Very Satisfied','Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' then 1 Else 0 End 
    ) Else 0 End) AS [Psat_Score(VN)],
    /*Set up Psat_survey(Ame)*/
    SUM(Case when CSAT_CMB_RAW.[Language] = 'English (American)' then (
    Case When CSAT_CMB_RAW.[Csat 2.0 Score] <> 'No Answer' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' then 1 Else 0 End 
    ) Else 0 End) AS [Psat_survey(Ame)],
    /*Set up Psat_Score(Ame)*/
    SUM(Case when CSAT_CMB_RAW.[Language] = 'English (American)' then (
    Case When CSAT_CMB_RAW.[Csat 2.0 Score] in ('Very Satisfied','Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' then 1 Else 0 End 
    ) Else 0 End) AS [Psat_Score(Ame)],
    /*Set up Psat_survey(Bri)*/
    SUM(Case when CSAT_CMB_RAW.[Language] = 'English (Great Britain)' then (
    Case When CSAT_CMB_RAW.[Csat 2.0 Score] <> 'No Answer' AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' then 1 Else 0 End 
    ) Else 0 End) AS [Psat_survey(Bri)],
    /*Set up Psat_Score(Bri)*/
    SUM(Case when CSAT_CMB_RAW.[Language] = 'English (Great Britain)' then (
    Case When CSAT_CMB_RAW.[Csat 2.0 Score] in ('Very Satisfied','Satisfied') AND CSAT_CMB_RAW.[CSAT/PSAT] = 'PSAT' then 1 Else 0 End 
    ) Else 0 End) AS [Psat_Score(Bri)]
    FROM CSAT_CMB_RAW
    LEFT JOIN ROSTER_RAW ON ROSTER_RAW.[Emp ID] = CSAT_CMB_RAW.[Employee_ID] AND ROSTER_RAW.[Date] = CSAT_CMB_RAW.[Date]
    GROUP BY CSAT_CMB_RAW.[Date], CSAT_CMB_RAW.[Employee_ID]
    ),
    -- Create BCOM.Target_LOB 1 (RAW)
    Target_LOB_RAW As (
    Select 
    [Week],[Tenure days],[LOB],[Overall CPH tar],[Phone CPH tar],[Non Phone CPH tar],[Quality - Customer Impact tar],[Quality - Business Impact tar],[Quality - Compliance Impact tar],
    [Quality - Overall tar],[AHT Phone tar],[AHT Non-phone tar],[AHT Overall tar],[Hold (phone) tar],[AACW (phone) tar],[Avg Talk Time tar],[Phone CSAT tar],[Non phone CSAT tar],
    [Overall CSAT tar],[PSAT tar],[PSAT Vietnamese tar],[PSAT English (American) tar],[PSAT English (Great Britain) tar],[CSAT Reso tar],[Quality - personalization tar],[Quality - proactivity tar],[Quality - resolution tar]
    From BCOM.KPI_Target
    ),
    -- Create BCOM.Target_LOBGROUP 1 (RAW)
    Target_LOBGROUP_RAW AS (
    Select [Week],[Tenure days],[LOB Group],[Overall CPH tar],[Phone CPH tar],[Non Phone CPH tar],[Quality - Customer Impact tar],[Quality - Business Impact tar],[Quality - Compliance Impact tar],
    [Quality - Overall tar],[AHT Phone tar],[AHT Non-phone tar],[AHT Overall tar],[Hold (phone) tar],[AACW (phone) tar],[Avg Talk Time tar],[Phone CSAT tar],[Non phone CSAT tar],
    [Overall CSAT tar],[PSAT tar],[PSAT Vietnamese tar],[PSAT English (American) tar],[PSAT English (Great Britain) tar],[CSAT Reso tar],[Quality - personalization tar],[Quality - proactivity tar],[Quality - resolution tar]
    From BCOM.KPI_Target Where [LOB] IS NULL
    ),
    -- Create BCOM.Quality 1 (RAW)
    Quality_RAW AS (
    SELECT [eval_date] AS [Date], Staff_RAW.[Employee_ID],
    SUM(CASE WHEN [sections] = 'CUSTOMER'   THEN ISNULL([score_n],0) ELSE 0 END)               AS [customer_score],
    SUM(CASE WHEN [sections] = 'CUSTOMER'   THEN ISNULL([Score_Question_Weight],0) ELSE 0 END) AS [customer_weight],
    SUM(CASE WHEN [sections] = 'BUSINESS'   THEN ISNULL([score_n],0) ELSE 0 END)               AS [business_score],
    SUM(CASE WHEN [sections] = 'BUSINESS'   THEN ISNULL([Score_Question_Weight],0) ELSE 0 END) AS [business_weight],
    SUM(CASE WHEN [sections] = 'COMPLIANCE'   THEN ISNULL([score_n],0) ELSE 0 END)               AS [compliance_score],
    SUM(CASE WHEN [sections] = 'COMPLIANCE'   THEN ISNULL([Score_Question_Weight],0) ELSE 0 END) AS [compliance_weight],
    SUM(CASE WHEN [sections] = 'PERSONALIZATION'   THEN ISNULL([score_n],0) ELSE 0 END)               AS [personalization_score],
    SUM(CASE WHEN [sections] = 'PERSONALIZATION'   THEN ISNULL([Score_Question_Weight],0) ELSE 0 END) AS [personalization_weight],
    SUM(CASE WHEN [sections] = 'PROACTIVITY' THEN ISNULL([score_n],0) ELSE 0 END)               AS [proactivity_score],
    SUM(CASE WHEN [sections] = 'PROACTIVITY' THEN ISNULL([Score_Question_Weight],0) ELSE 0 END) AS [proactivity_weight],
    SUM(CASE WHEN [sections] = 'RESOLUTION' THEN ISNULL([score_n],0) ELSE 0 END)               AS [resolution_score],
    SUM(CASE WHEN [sections] = 'RESOLUTION' THEN ISNULL([Score_Question_Weight],0) ELSE 0 END) AS [resolution_weight]
    FROM BCOM.Quality
    LEFT JOIN Staff_RAW ON [agent_username] = Staff_RAW.[Booking Login ID]
    WHERE Staff_RAW.[Employee_ID] IS NOT NULL 
    GROUP BY [eval_date], Staff_RAW.[Employee_ID]
    ),
    -- Create BCOM.WpSummary 1 (RAW)
    WpSummary_RAW AS (
    SELECT [Date], Staff_RAW.[Employee_ID],   
    Sum(ISNULL(([length]*24*3600),0))                                                                                        AS [Total Ploted(s)],
    Sum(ISNULL((Case When [Scheduled Activity] in ('Open Time','Email 1') THEN ([length]*24*3600) ELSE Null END),0))         AS [Plotted Productive(s)],
    Sum(ISNULL((Case When [Scheduled Activity] in ('Coaching 1:1','Team Meeting',
      'Coaching 1:1 Offline','Training A','Training N','Training U','Training Q') THEN ([length]*24*3600) ELSE Null END),0)) AS [Plotted Downtime(s)],
    Sum(ISNULL((Case When [Scheduled Activity] = 'Open Time' THEN ([length]*24*3600) ELSE Null END),0))                      AS [Plotted Phone(s)],
    Sum(ISNULL((Case When [Scheduled Activity] = 'Email 1' THEN ([length]*24*3600) ELSE Null END),0))                        AS [Plotted Picklist(s)],
    Sum(ISNULL((Case When [Scheduled Activity] = 'Break Offline' THEN ([length]*24*3600) else Null END),0))                  AS [Break_Offline Ploted(s)],
    Sum(ISNULL((Case When [Scheduled Activity] = 'Lunch' THEN ([length]*24*3600) ELSE Null END),0))                          AS [Lunch Ploted(s)],
    Sum(ISNULL((Case When [Scheduled Activity] = 'Coaching 1:1' THEN ([length]*24*3600) ELSE Null END),0))                   AS [Coaching Ploted(s)],
    Sum(ISNULL((Case When [Scheduled Activity] = 'Team Meeting' THEN ([length]*24*3600) ELSE Null END),0))                   AS [Team_Meeting Ploted(s)],
    Sum(ISNULL((Case When [Scheduled Activity] = 'Break' THEN ([length]*24*3600) ELSE Null END),0))                          AS [Break Ploted(s)],
    Sum(ISNULL((Case When [Scheduled Activity] = 'Training' THEN ([length]*24*3600) ELSE Null END),0))                       AS [Training Ploted(s)],
    Sum(ISNULL((Case When [Scheduled Activity] = 'Training Offline' THEN ([length]*24*3600) ELSE Null END),0))               AS [Training_Offline Ploted(s)],
    Sum(ISNULL((Case When [Scheduled Activity] = 'Termination' THEN ([length]*24*3600) ELSE Null END),0))                    AS [Termination Ploted(s)]
    FROM BCOM.WpSummary LEFT JOIN Staff_RAW ON [Agent ID] = Staff_RAW.[IEX] GROUP BY [Date], Staff_RAW.[Employee_ID]
    ),
    -- Create BCOM.AHT 1 (RAW)
    AHT_RAW AS (
    Select 
    Staff_RAW.[Employee_ID], [Date], 
    SUM(Case When [Measure Names] = 'Talk Time' then [Measure Values] else 0 end) AS [Talk_Time(s)],
    SUM(Case When [Measure Names] = 'Total Inbound Calls' then [Measure Values] else 0 end) AS [Talk_Count],
    SUM(Case When [Measure Names] = 'After Call Work Time' then [Measure Values] else 0 end) AS [Wrap_Time(s)],
    SUM(Case When [Measure Names] = 'Total Inbound Calls' then [Measure Values] else 0 end) AS [Wrap_Count],
    SUM(Case When [Measure Names] = 'Hold Time' then [Measure Values] else 0 end) AS [Hold_Time(s)],
    SUM(Case When [Measure Names] = 'Total Inbound Calls' then [Measure Values] else 0 end) AS [Hold_Count],
    SUM(Case When [Measure Names] = 'Inbound Handling Time' then [Measure Values] else 0 end) AS [Total_IB(s)],
    SUM(Case When [Measure Names] = 'Total Handling Time' then [Measure Values] else 0 end) AS [AHT_Phone_time(s)],
    SUM(Case When [Measure Names] = 'Total Inbound Calls' then [Measure Values] else 0 end) AS [AHT_Phone_Count],
    SUM(Case When [Measure Names] = 'Total Handling Time (seconds)' then [Measure Values] else 0 end) AS [AHT_NonPhone_time(s)],
    SUM(Case When [Measure Names] = 'Number of handled items' then [Measure Values] else 0 end) AS [AHT_NonPhone_Count],
    SUM(Case When [Measure Names] = 'Number of handled Chat items' then [Measure Values] else 0 end) AS [LC_Count],
    SUM(Case When [Measure Names] = 'Total LiveChat Handling Time (seconds)' then [Measure Values] else 0 end) AS [LC_Handling(s)],
    SUM(Case When [Measure Names] = 'LiveChat After Call Work Time' then [Measure Values] else 0 end) AS [LC_ACW(s)],
    SUM(Case When [Measure Names] = 'LiveChat Hold Time' then [Measure Values] else 0 end) AS [LC_Hold(s)],
    SUM(Case When [Measure Names] = 'LiveChat Talk Time' then [Measure Values] else 0 end) AS [LC_Talk(s)],
    SUM(Case When [Measure Names] = 'Total LiveChat Handling Time (seconds)' then [Measure Values] else 0 end) + SUM(Case When [Measure Names] = 'Total Handling Time' then [Measure Values] else 0 end) + SUM(Case When [Measure Names] = 'Total Handling Time (seconds)' then [Measure Values] else 0 end) AS [Overall_AHT_Time],
    SUM(Case When [Measure Names] = 'Number of handled Chat items' then [Measure Values] else 0 end) + SUM(Case When [Measure Names] = 'Total Inbound Calls' then [Measure Values] else 0 end) + SUM(Case When [Measure Names] = 'Number of handled items' then [Measure Values] else 0 end) AS [Overall_AHT_Count]
    From BCOM.AHT2
    LEFT JOIN Staff_RAW ON [Agent Name Display] = Staff_RAW.[TED Name]
    WHERE Staff_RAW.[Employee_ID] IS NOT NULL
    Group by Staff_RAW.[Employee_ID],[Date]
    ),
    -- Create BCOM.RONA 1 (RAW)
    RONA_RAW As (
    Select Staff_RAW.[Employee_ID], CAST([DateTime] AS TIME) AS [Time], CAST([DateTime] AS DATE) AS [Date], DATEADD(DAY, -1, CAST([DateTime] AS DATE)) AS [D-1], RONA, ROSTER_RAW.[Shift_type] From BCOM.RONA
    LEFT JOIN Staff_RAW ON Staff_RAW.[CUIC Name] = [Agent]
    LEFT JOIN ROSTER_RAW ON ROSTER_RAW.[Date] = CAST([DateTime] AS DATE) AND ROSTER_RAW.[Emp ID] = Staff_RAW.[Employee_ID]
    ),
    -- Create BCOM.RONA 2 (Add: Session Date)
    RONA_RAW2 AS (
    SELECT 
    CASE WHEN (RONA_RAW.[Shift_type] <> 'DS' OR RONA_RAW.[Shift_type] IS NULL) AND ROSTER_RAW.[Shift_type] = 'NS' AND RONA_RAW.[Time] < '12:00:00' THEN RONA_RAW.[D-1] ELSE RONA_RAW.[Date] END AS [Session Date], RONA_RAW.[Employee_ID], SUM(RONA_RAW.[RONA]) AS [#RONA]
    FROM RONA_RAW
    LEFT JOIN ROSTER_RAW ON ROSTER_RAW.[Date] =  RONA_RAW.[D-1] AND ROSTER_RAW.[Emp ID] = RONA_RAW.[Employee_ID]
    GROUP BY (CASE WHEN (RONA_RAW.[Shift_type] <> 'DS' OR RONA_RAW.[Shift_type] IS NULL) AND ROSTER_RAW.[Shift_type] = 'NS' AND RONA_RAW.[Time] < '12:00:00' THEN RONA_RAW.[D-1] ELSE RONA_RAW.[Date] END), RONA_RAW.[Employee_ID]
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
    -- Create EEAAO 1 (RAW)
    EEAAO_RAW AS (
    SELECT
    ROSTER_RAW.[YEAR], ROSTER_RAW.[MONTH], COALESCE(ROSTER_RAW.[Date],CSAT_CMB_RAW2.[Date]) AS [Date], ROSTER_RAW.[Week_num], ROSTER_RAW.[Week_day], ROSTER_RAW.[DPE_ID], ROSTER_RAW.[DPE_Name], ROSTER_RAW.[OM_ID], ROSTER_RAW.[OM_Name], 
    ROSTER_RAW.[TL_ID], ROSTER_RAW.[TL_Name], COALESCE(ROSTER_RAW.[Emp ID],CSAT_CMB_RAW2.[Employee_ID]) AS [Emp ID], ROSTER_RAW.[Emp_Name], ROSTER_RAW.[Work Type], ROSTER_RAW.[Wave], ROSTER_RAW.[Booking Login ID], ROSTER_RAW.[TED Name], ROSTER_RAW.[cnx_email], ROSTER_RAW.[Booking Email], 
    ROSTER_RAW.[CUIC Name], ROSTER_RAW.[PST_Start_Date], ROSTER_RAW.[Termination/Transfer], ROSTER_RAW.[Tenure], ROSTER_RAW.[Tenure days], ROSTER_RAW.[LOB], ROSTER_RAW.[LOB Group], PremHday_RAW.[Holiday],
    RAMCO_RAW.[Ramco_Code], ROSTER_RAW.[Shift], ROSTER_RAW.[Original_Shift], ROSTER_RAW.[week_shift], ROSTER_RAW.[week_off], ROSTER_RAW.[Shift_definition], ROSTER_RAW.[Shift_type],
    /*Set up ATD Mismatch*/
    Case
        When RAMCO_RAW.[Ramco_Code] = 'PO' AND ROSTER_RAW.[Shift] = 'OFF' THEN 'Valid'
	    When RAMCO_RAW.[Ramco_Code] = 'PR' AND ROSTER_RAW.[Shift] = 'HAL' THEN 'ATD MM'
	    When RAMCO_RAW.[Ramco_Code] = 'HAL' AND ROSTER_RAW.[Shift] <> 'HAL' THEN 'ATD MM'
	    When RAMCO_RAW.[Ramco_Code] = 'HLWP' AND ROSTER_RAW.[Shift] <> 'HAL' THEN 'ATD MM'
        When RAMCO_RAW.[Ramco_Code] is Null AND ROSTER_RAW.[Shift] IS NOT Null THEN Null  
        When RAMCO_RAW.[Ramco_Code] IS NOT Null AND ROSTER_RAW.[Shift] is Null THEN Null
        When RAMCO_RAW.[Ramco_Code] is Null AND ROSTER_RAW.[Shift] is Null THEN 'Valid'
        When RAMCO_RAW.[Ramco_Code] = 'AB' AND ROSTER_RAW.[Shift_definition] = 'WORK' THEN 'Valid'
        When (Case When Roster_Raw.[Shift_definition] = 'WORK' Then 'WORK'
                   When Roster_Raw.[Shift_definition] is Null then Null Else 'OFF' End) = RAMCO_RAW.[Ramco_Define] THEN 'Valid'
    Else 'ATD MM' End As [ATD_Mismatch],
    /*Set up GAP Shift*/
    CASE 
    WHEN 
    DATEADD(SECOND,75600,(
    DATEADD(SECOND,
    DATEDIFF(SECOND,CAST('00:00:00' AS TIME), TIMEFROMPARTS(TRY_CAST(SUBSTRING(ROSTER_Pre1_RAW.[Shift], 1, 2) AS INT),TRY_CAST(SUBSTRING(ROSTER_Pre1_RAW.[Shift], 3, 2) AS INT), 0, 0, 0)),
    CAST(ROSTER_Pre1_RAW.[Date-1] AS DATETIME)))) IS NULL OR
    DATEADD(SECOND,
    DATEDIFF(SECOND,CAST('00:00:00' AS TIME), TIMEFROMPARTS(TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 1, 2) AS INT),TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 3, 2) AS INT), 0, 0, 0)),
    CAST(Roster_Raw.[Date] AS DATETIME)) IS NULL THEN 0
    WHEN 
    DATEADD(SECOND,75600,(
    DATEADD(SECOND,
    DATEDIFF(SECOND,CAST('00:00:00' AS TIME), TIMEFROMPARTS(TRY_CAST(SUBSTRING(ROSTER_Pre1_RAW.[Shift], 1, 2) AS INT),TRY_CAST(SUBSTRING(ROSTER_Pre1_RAW.[Shift], 3, 2) AS INT), 0, 0, 0)),
    CAST(ROSTER_Pre1_RAW.[Date-1] AS DATETIME))))
    >
    DATEADD(SECOND,
    DATEDIFF(SECOND,CAST('00:00:00' AS TIME), TIMEFROMPARTS(TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 1, 2) AS INT),TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 3, 2) AS INT), 0, 0, 0)),
    CAST(Roster_Raw.[Date] AS DATETIME)) THEN 1 ELSE 0 END AS [Gap_Shift],
    SUM(CASE WHEN RAMCO_RAW.[Ramco_Code] = 'PO' THEN 1 ELSE 0 END) OVER (PARTITION BY ROSTER_RAW.[YEAR],ROSTER_RAW.[MONTH],ROSTER_RAW.[Emp ID] ORDER BY ROSTER_RAW.[Date]) AS [PO_Count(MTD)],   
    SUM(CASE WHEN RAMCO_RAW.[Ramco_Code] = 'PR' THEN 1 ELSE 0 END) OVER (PARTITION BY ROSTER_RAW.[YEAR],ROSTER_RAW.[MONTH],ROSTER_RAW.[Emp ID] ORDER BY ROSTER_RAW.[Date]) AS [PR_Count(MTD)],
    /*Set up OverConsecutive*/
    CASE
    WHEN RAMCO_RAW.[Ramco_Define] = 'WORK' And (RAMCO_RAW_Pre1.[Ramco_Define_Pre1] = 'OFF' OR RAMCO_RAW_Pre1.[Ramco_Define_Pre1] is Null) Then '1' WHEN RAMCO_RAW.[Ramco_Define] = 'WORK' And RAMCO_RAW_Pre1.[Ramco_Define_Pre1] = 'WORK' And (RAMCO_RAW_Pre2.[Ramco_Define_Pre2] = 'OFF' OR RAMCO_RAW_Pre2.[Ramco_Define_Pre2] is Null) Then '2'
    WHEN RAMCO_RAW.[Ramco_Define] = 'WORK' And RAMCO_RAW_Pre1.[Ramco_Define_Pre1] = 'WORK' And RAMCO_RAW_Pre2.[Ramco_Define_Pre2] = 'WORK' And (RAMCO_RAW_Pre3.[Ramco_Define_Pre3] = 'OFF' OR RAMCO_RAW_Pre3.[Ramco_Define_Pre3] is Null) Then '3'
    WHEN RAMCO_RAW.[Ramco_Define] = 'WORK' And RAMCO_RAW_Pre1.[Ramco_Define_Pre1] = 'WORK' And RAMCO_RAW_Pre2.[Ramco_Define_Pre2] = 'WORK' And RAMCO_RAW_Pre3.[Ramco_Define_Pre3] = 'WORK' And (RAMCO_RAW_Pre4.[Ramco_Define_Pre4] = 'OFF' OR RAMCO_RAW_Pre4.[Ramco_Define_Pre4] is Null) Then '4'
    WHEN RAMCO_RAW.[Ramco_Define] = 'WORK' And RAMCO_RAW_Pre1.[Ramco_Define_Pre1] = 'WORK' And RAMCO_RAW_Pre2.[Ramco_Define_Pre2] = 'WORK' And RAMCO_RAW_Pre3.[Ramco_Define_Pre3] = 'WORK' And RAMCO_RAW_Pre4.[Ramco_Define_Pre4] = 'WORK' And (RAMCO_RAW_Pre5.[Ramco_Define_Pre5] = 'OFF' OR RAMCO_RAW_Pre5.[Ramco_Define_Pre5] is Null) Then '5'
    WHEN RAMCO_RAW.[Ramco_Define] = 'WORK' And RAMCO_RAW_Pre1.[Ramco_Define_Pre1] = 'WORK' And RAMCO_RAW_Pre2.[Ramco_Define_Pre2] = 'WORK' And RAMCO_RAW_Pre3.[Ramco_Define_Pre3] = 'WORK' And RAMCO_RAW_Pre4.[Ramco_Define_Pre4] = 'WORK' And RAMCO_RAW_Pre5.[Ramco_Define_Pre5] = 'WORK' And (RAMCO_RAW_Pre6.[Ramco_Define_Pre6] = 'OFF' OR RAMCO_RAW_Pre6.[Ramco_Define_Pre6] is Null) Then '6'
    WHEN RAMCO_RAW.[Ramco_Define] = 'WORK' And RAMCO_RAW_Pre1.[Ramco_Define_Pre1] = 'WORK' And RAMCO_RAW_Pre2.[Ramco_Define_Pre2] = 'WORK' And RAMCO_RAW_Pre3.[Ramco_Define_Pre3] = 'WORK' And RAMCO_RAW_Pre4.[Ramco_Define_Pre4] = 'WORK' And RAMCO_RAW_Pre5.[Ramco_Define_Pre5] = 'WORK' And RAMCO_RAW_Pre6.[Ramco_Define_Pre6] = 'WORK' Then 'OverConsecutive'
    ELSE '0' END AS [OverConsecutive],
    EPS_RAW4.[Login], EPS_RAW4.[Logout], ISNULL(LogoutCount_RAW.[Logout_Count],0) AS [Logout_Count], 
    /*Set up Late-Soon*/
    ISNULL(Case when RAMCO_RAW.[Ramco_Code] in ('PR','PH','PI') then 
    (
    Case When --When they Late & Soon => 'Late-Soon'
    (
    CASE WHEN 
    DATEADD(minute, 15, 
    DATEADD(SECOND,
    DATEDIFF(SECOND,CAST('00:00:00' AS TIME), TIMEFROMPARTS(TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 1, 2) AS INT),TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 3, 2) AS INT), 0, 0, 0)),
    CAST(ROSTER_RAW.[Date] AS DATETIME))) 
    < EPS_RAW4.[Login] THEN 'Late' ELSE '' END
    ) = 'Late'
    AND
    (
    CASE 
    WHEN ROSTER_RAW.[Shift] = '1500-0000'
    AND 
    DATEADD(minute, 45, 
    DATEADD(hour, 23,
    CAST(ROSTER_RAW.[Date] AS DATETIME))) 
    > EPS_RAW4.[Logout] THEN 'Soon'
    WHEN ROSTER_RAW.[Shift] <> '1500-0000'
    AND 
    DATEADD(second, 31500, 
    DATEADD(SECOND,
    DATEDIFF(SECOND,CAST('00:00:00' AS TIME), TIMEFROMPARTS(TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 1, 2) AS INT),TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 3, 2) AS INT), 0, 0, 0)),
    CAST(ROSTER_RAW.[Date] AS DATETIME))) 
    > EPS_RAW4.[Logout] THEN 'Soon' ELSE '' END
    ) = 'Soon' 
    Then 'Late-Soon'
    Else --When they Late or Soon => Concat(Late,Soon)
    (
    CASE WHEN 
    DATEADD(minute, 15, 
    DATEADD(SECOND,
    DATEDIFF(SECOND,CAST('00:00:00' AS TIME), TIMEFROMPARTS(TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 1, 2) AS INT),TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 3, 2) AS INT), 0, 0, 0)),
    CAST(ROSTER_RAW.[Date] AS DATETIME))) 
    < EPS_RAW4.[Login] THEN 'Late' ELSE '' END
    ) + (
    CASE 
    WHEN ROSTER_RAW.[Shift] = '1500-0000'
    AND 
    DATEADD(minute, 45, 
    DATEADD(hour, 23,
    CAST(ROSTER_RAW.[Date] AS DATETIME))) 
    > EPS_RAW4.[Logout] THEN 'Soon'
    WHEN ROSTER_RAW.[Shift] <> '1500-0000'
    AND 
    DATEADD(second, 31500, 
    DATEADD(SECOND,
    DATEDIFF(SECOND,CAST('00:00:00' AS TIME), TIMEFROMPARTS(TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 1, 2) AS INT),TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 3, 2) AS INT), 0, 0, 0)),
    CAST(ROSTER_RAW.[Date] AS DATETIME))) 
    > EPS_RAW4.[Logout] THEN 'Soon' ELSE '' END
    ) End) Else Null End,'') As [Late-Soon],
    /*Set up PR<8.75*/
    Case When ISNULL(EPS_RAW4.[StaffTime(s)],0)  +  ISNULL(ExceptionReq_RAW.[Req_Second],0) < 31500 and RAMCO_RAW.[Ramco_Code] = 'PR' Then 1 Else 0 End As [PR<8.75],
    /*Set up LoggedInOnOffDay*/
    Case When 
    (Case when ROSTER_RAW.[Shift_definition] = 'WORK' Then 'WORK' when ROSTER_RAW.[Shift_definition] is Null then Null Else 'OFF' END) = 'OFF'
    And RAMCO_RAW.[Ramco_Define] = 'OFF'
    And ISNULL(EPS_RAW4.[StaffTime(s)],0) > 60 
    Then 1 Else 0 End as [LoggedInOnOffDay],
    ISNULL(RegisteredOT_RAW.[OT_Registered(s)],0) AS [OT_Registered(s)], ISNULL(RegisteredOT_RAW.[OT_Registered_Type],'') AS [OT_Registered_Type],

    /*Set up Approve OT (s)*/
    ISNULL((CASE 
    --When OT_Regisster <= 0 or Ramco not in [PH,PR,PO] then 0
    WHEN ISNULL(RegisteredOT_RAW.[OT_Registered(s)],0) <= 0 or RAMCO_RAW.[Ramco_Code] not in ('PH','PR','PO') THEN 0
    --WHen Extra rendered hours >= 0 then OT_Regisster
    WHEN
    --Extra rendered = Delivery + Break + Exception - STANDARD
    ((ISNULL(EPS_RAW4.[On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Special_Task(s)],0) + ISNULL(EPS_RAW4.[Meeting(s)],0) + 
      ISNULL(EPS_RAW4.[Training(s)],0) + ISNULL(EPS_RAW4.[New_Hire_Training(s)],0) + ISNULL(EPS_RAW4.[Break(s)],0) + ISNULL(ExceptionReq_RAW.[Req_Second],0)) - 
    --STANDARD
    (CASE WHEN RAMCO_RAW.[Ramco_Code] = 'PR' Or (RAMCO_RAW.[Ramco_Code] = 'PH' AND ROSTER_RAW.[Original_Shift] <> 'OFF') THEN RegisteredOT_RAW.[OT_Registered(s)] + (8*3600)
          WHEN RAMCO_RAW.[Ramco_Code] = 'PO' Or (RAMCO_RAW.[Ramco_Code] = 'PH' AND ROSTER_RAW.[Original_Shift] = 'OFF') THEN RegisteredOT_RAW.[OT_Registered(s)] ELSE 0 END)) >= 0 THEN RegisteredOT_RAW.[OT_Registered(s)]
    --When OT_Regisster + Extra_rendered_hours < 0 then 0
          WHEN RegisteredOT_RAW.[OT_Registered(s)] + --Extra rendered hours
    ((ISNULL(EPS_RAW4.[On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Special_Task(s)],0) + ISNULL(EPS_RAW4.[Meeting(s)],0) + 
      ISNULL(EPS_RAW4.[Training(s)],0) + ISNULL(EPS_RAW4.[New_Hire_Training(s)],0) + ISNULL(EPS_RAW4.[Break(s)],0) + ISNULL(ExceptionReq_RAW.[Req_Second],0)) - 
    (CASE WHEN RAMCO_RAW.[Ramco_Code] = 'PR' Or (RAMCO_RAW.[Ramco_Code] = 'PH' AND ROSTER_RAW.[Original_Shift] <> 'OFF') THEN RegisteredOT_RAW.[OT_Registered(s)] + (8*3600)
          WHEN RAMCO_RAW.[Ramco_Code] = 'PO' Or (RAMCO_RAW.[Ramco_Code] = 'PH' AND ROSTER_RAW.[Original_Shift] = 'OFF') THEN RegisteredOT_RAW.[OT_Registered(s)] ELSE 0 END)) < 0 THEN 0
    --else  OT_Regisster + Extra_rendered_hours 
          ELSE RegisteredOT_RAW.[OT_Registered(s)] + --Extra rendered hours
    ((ISNULL(EPS_RAW4.[On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Special_Task(s)],0) + ISNULL(EPS_RAW4.[Meeting(s)],0) + 
      ISNULL(EPS_RAW4.[Training(s)],0) + ISNULL(EPS_RAW4.[New_Hire_Training(s)],0) + ISNULL(EPS_RAW4.[Break(s)],0) + ISNULL(ExceptionReq_RAW.[Req_Second],0)) - 
    (CASE WHEN RAMCO_RAW.[Ramco_Code] = 'PR' Or (RAMCO_RAW.[Ramco_Code] = 'PH' AND ROSTER_RAW.[Original_Shift] <> 'OFF') THEN RegisteredOT_RAW.[OT_Registered(s)] + (8*3600)
          WHEN RAMCO_RAW.[Ramco_Code] = 'PO' Or (RAMCO_RAW.[Ramco_Code] = 'PH' AND ROSTER_RAW.[Original_Shift] = 'OFF') THEN RegisteredOT_RAW.[OT_Registered(s)] ELSE 0 END)) END),0) AS [Approve OT(s)],

    ISNULL(OTRAMCO_RAW.[OT_Ramco(s)],0) AS [OT_Ramco(s)], ISNULL(OTRAMCO_RAW.[PH_Ramco(s)],0) AS [PH_Ramco(s)], ISNULL(OTRAMCO_RAW.[NSA_Ramco(s)],0) AS [NSA_Ramco(s)],
    /*Set up LoggedOutAfterShift*/
    Case When EPS_RAW4.[Logout] >  --Time should out
    (Case when RAMCO_RAW.[Ramco_Code] in ('PR','PH','PI') then   
    DATEADD(second, COALESCE(RegisteredOT_RAW.[OT_Registered(s)], 0) + 33300, 
    DATEADD(SECOND,
    DATEDIFF(SECOND,CAST('00:00:00' AS TIME), TIMEFROMPARTS(TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 1, 2) AS INT),TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 3, 2) AS INT), 0, 0, 0)),
    CAST(ROSTER_RAW.[Date] AS DATETIME)))
    When RAMCO_RAW.[Ramco_Code] = 'PO' then
    DATEADD(second, 33300, 
    DATEADD(SECOND,
    DATEDIFF(SECOND,CAST('00:00:00' AS TIME), TIMEFROMPARTS(TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 1, 2) AS INT),TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 3, 2) AS INT), 0, 0, 0)),
    CAST(ROSTER_RAW.[Date] AS DATETIME)))
    Else Null End) Then 1 Else 0 End as [NotLoggedOutAfterShift],
    /*Set up LoggedInBeforeShift*/
    Case When EPS_RAW4.[Login] <  --Time should in
    (Case when RAMCO_RAW.[Ramco_Code] in ('PR','PH','PI') then
    DATEADD(second, -(CAST(ISNULL(RegisteredOT_RAW.[OT_Registered(s)], 0) AS INT) + 1200), 
    DATEADD(SECOND,
    DATEDIFF(SECOND,CAST('00:00:00' AS TIME), TIMEFROMPARTS(TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 1, 2) AS INT),TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 3, 2) AS INT), 0, 0, 0)),
    CAST(ROSTER_RAW.[Date] AS DATETIME)))	  
    When RAMCO_RAW.[Ramco_Code] = 'PO' then
    DATEADD(second, -1200, 
    DATEADD(SECOND,
    DATEDIFF(SECOND,CAST('00:00:00' AS TIME), TIMEFROMPARTS(TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 1, 2) AS INT),TRY_CAST(SUBSTRING(ROSTER_RAW.[Shift], 3, 2) AS INT), 0, 0, 0)),
    CAST(ROSTER_RAW.[Date] AS DATETIME)))
    Else Null End) Then 1 Else 0 End as [LoggedInBeforeShift],
    /*Set up LowPerf*/
    Case when
    ISNULL(AHT_RAW.[Overall_AHT_Count],0)/
    CASE 
        WHEN ISNULL(CASE WHEN   (ISNULL(EPS_RAW4.[On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Special_Task(s)],0)) = 0 THEN 1    ELSE     (ISNULL(EPS_RAW4.[On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Special_Task(s)],0)) END ,0)/3600 = 0 THEN 1 
        ELSE ISNULL(CASE WHEN   (ISNULL(EPS_RAW4.[On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Special_Task(s)],0)) = 0 THEN 1    ELSE     (ISNULL(EPS_RAW4.[On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Special_Task(s)],0)) END ,0)/3600
    END
    < 2    AND RAMCO_RAW.[Ramco_Define] = 'WORK' THEN 1 ELSE 0 END AS [LowPerf],
    ISNULL(ExceptionReq_RAW.[Req_Second],0) AS [ExceptionReq(s)],
    ISNULL(RONA_RAW2.[#RONA],0) AS [#RONA], ISNULL(CUIC_RAW2.[AgentAvailTime(s)],0) AS [AgentAvailTime(s)], ISNULL(CUIC_RAW2.[CUICLoggedTime(s)],0) AS [CUICLoggedTime(s)],
    /*Productive Hour*/
    ISNULL(EPS_RAW4.[On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Special_Task(s)],0) AS [Productive(s)],
    ISNULL(EPS_RAW4.[Night_On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Night_Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Night_Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Night_Special_Task(s)],0) AS [Night_Productive(s)],
    ISNULL(EPS_RAW4.[Day_On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Day_Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Day_Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Day_Special_Task(s)],0) AS [Day_Productive(s)],
    /*DownTime Hour*/
    ISNULL(EPS_RAW4.[Meeting(s)],0) + ISNULL(EPS_RAW4.[Training(s)],0) + ISNULL(EPS_RAW4.[New_Hire_Training(s)],0) AS [Downtime(s)],
    ISNULL(EPS_RAW4.[Night_Meeting(s)],0) + ISNULL(EPS_RAW4.[Night_Training(s)],0) + ISNULL(EPS_RAW4.[Night_New_Hire_Training(s)],0) AS [Night_Downtime(s)],
    ISNULL(EPS_RAW4.[Day_Meeting(s)],0) + ISNULL(EPS_RAW4.[Day_Training(s)],0) + ISNULL(EPS_RAW4.[Day_New_Hire_Training(s)],0) AS [Day_Downtime(s)],
    /*Delivery Hour*/
    ISNULL(EPS_RAW4.[On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Special_Task(s)],0) + ISNULL(EPS_RAW4.[Meeting(s)],0) + ISNULL(EPS_RAW4.[Training(s)],0) + ISNULL(EPS_RAW4.[New_Hire_Training(s)],0) AS [Delivery(s)],
    ISNULL(EPS_RAW4.[Night_On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Night_Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Night_Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Night_Special_Task(s)],0) + ISNULL(EPS_RAW4.[Night_Meeting(s)],0) + ISNULL(EPS_RAW4.[Night_Training(s)],0) + ISNULL(EPS_RAW4.[Night_New_Hire_Training(s)],0) AS [Night_Delivery(s)],
    ISNULL(EPS_RAW4.[Day_On_Contact_Time(s)],0) + ISNULL(EPS_RAW4.[Day_Picklist_off_Phone(s)],0) + ISNULL(EPS_RAW4.[Day_Ready_Talking(s)],0) + ISNULL(EPS_RAW4.[Day_Special_Task(s)],0) + ISNULL(EPS_RAW4.[Day_Meeting(s)],0) + ISNULL(EPS_RAW4.[Day_Training(s)],0) + ISNULL(EPS_RAW4.[Day_New_Hire_Training(s)],0) AS [Day_Delivery(s)],
    AHT_RAW.[LC_Count], AHT_RAW.[LC_Handling(s)], AHT_RAW.[LC_ACW(s)], AHT_RAW.[LC_Hold(s)], AHT_RAW.[LC_Talk(s)], AHT_RAW.[Total_IB(s)], AHT_RAW.[Overall_AHT_Time], AHT_RAW.[Overall_AHT_Count], AHT_RAW.[AHT_Phone_time(s)], AHT_RAW.[AHT_Phone_Count], 
    AHT_RAW.[AHT_NonPhone_time(s)], AHT_RAW.[AHT_NonPhone_Count], AHT_RAW.[Talk_Time(s)], AHT_RAW.[Talk_Count], AHT_RAW.[Wrap_Time(s)], AHT_RAW.[Wrap_Count], AHT_RAW.[Hold_Time(s)], AHT_RAW.[Hold_Count], 
    CSAT_CMB_RAW2.[Phone_CSAT_TP], CSAT_CMB_RAW2.[Phone_Survey_TP], CSAT_CMB_RAW2.[NonPhone_CSAT_TP], CSAT_CMB_RAW2.[NonPhone_Survey_TP], CSAT_CMB_RAW2.[Phone_CSAT_RS], CSAT_CMB_RAW2.[Phone_Survey_RS], 
    CSAT_CMB_RAW2.[NonPhone_CSAT_RS], CSAT_CMB_RAW2.[NonPhone_Survey_RS], CSAT_CMB_RAW2.[Phone_CSAT], CSAT_CMB_RAW2.[Phone_Survey], CSAT_CMB_RAW2.[LC_CSAT], CSAT_CMB_RAW2.[LC_Survey], CSAT_CMB_RAW2.[NonPhone_CSAT], CSAT_CMB_RAW2.[NonPhone_Survey], 
    CSAT_CMB_RAW2.[Csat Score], CSAT_CMB_RAW2.[Csat Survey], CSAT_CMB_RAW2.[Csat Score(UB)], CSAT_CMB_RAW2.[Csat Survey(UB)], CSAT_CMB_RAW2.[Csat Score(EN)], CSAT_CMB_RAW2.[Csat Survey(EN)], 
    CSAT_CMB_RAW2.[Csat Score(XU)], CSAT_CMB_RAW2.[Csat Survey(XU)], CSAT_CMB_RAW2.[Csat Score(VI-CSG)], CSAT_CMB_RAW2.[Csat Survey(VI-CSG)], CSAT_CMB_RAW2.[Csat Score(VI-CSG Overall)], 
    CSAT_CMB_RAW2.[Csat Survey(VI-CSG Overall)], CSAT_CMB_RAW2.[Psat_survey], CSAT_CMB_RAW2.[Psat_Score], CSAT_CMB_RAW2.[Psat_survey(VN)], CSAT_CMB_RAW2.[Psat_Score(VN)], CSAT_CMB_RAW2.[Psat_survey(Ame)], 
    CSAT_CMB_RAW2.[Psat_Score(Ame)], CSAT_CMB_RAW2.[Psat_survey(Bri)], CSAT_CMB_RAW2.[Psat_Score(Bri)], 
    Quality_RAW.[customer_score], Quality_RAW.[customer_weight], Quality_RAW.[business_score], Quality_RAW.[business_weight], Quality_RAW.[compliance_score], Quality_RAW.[compliance_weight],
    Quality_RAW.[personalization_score], Quality_RAW.[personalization_weight], Quality_RAW.[proactivity_score], Quality_RAW.[proactivity_weight], Quality_RAW.[resolution_score], Quality_RAW.[resolution_weight],
    WpSummary_RAW.[Total Ploted(s)], WpSummary_RAW.[Plotted Productive(s)], WpSummary_RAW.[Plotted Downtime(s)], WpSummary_RAW.[Plotted Phone(s)], WpSummary_RAW.[Plotted Picklist(s)], 
    WpSummary_RAW.[Break_Offline Ploted(s)], WpSummary_RAW.[Lunch Ploted(s)], WpSummary_RAW.[Coaching Ploted(s)], WpSummary_RAW.[Team_Meeting Ploted(s)], WpSummary_RAW.[Break Ploted(s)], 
    WpSummary_RAW.[Training Ploted(s)], WpSummary_RAW.[Training_Offline Ploted(s)], WpSummary_RAW.[Termination Ploted(s)], 
    /*Set up Attendance*/
    CASE WHEN ISNULL(CUIC_RAW2.[CUICLoggedTime(s)],0) > (ISNULL(ROSTER_RAW.[ScheduleSeconds(s)],0) + ISNULL(RegisteredOT_RAW.[OT_Registered(s)],0)) 
    THEN (ISNULL(ROSTER_RAW.[ScheduleSeconds(s)],0) + ISNULL(RegisteredOT_RAW.[OT_Registered(s)],0))
    ELSE ISNULL(CUIC_RAW2.[CUICLoggedTime(s)],0) END AS [Attendance(s)],
    ROSTER_RAW.[ScheduleSeconds(s)],
    EPS_RAW4.[StaffTime(s)], EPS_RAW4.[Night_StaffTime(s)], EPS_RAW4.[Day_StaffTime(s)], 
    EPS_RAW4.[Break(s)], EPS_RAW4.[Night_Break(s)], EPS_RAW4.[Day_Break(s)], 
    EPS_RAW4.[Global_Support(s)], EPS_RAW4.[Night_Global_Support(s)], EPS_RAW4.[Day_Global_Support(s)], 
    EPS_RAW4.[Loaner(s)], EPS_RAW4.[Night_Loaner(s)], EPS_RAW4.[Day_Loaner(s)], 
    EPS_RAW4.[Lunch(s)], EPS_RAW4.[Night_Lunch(s)], EPS_RAW4.[Day_Lunch(s)], 
    EPS_RAW4.[Mass_Issue(s)], EPS_RAW4.[Night_Mass_Issue(s)], EPS_RAW4.[Day_Mass_Issue(s)], 
    EPS_RAW4.[Meeting(s)], EPS_RAW4.[Night_Meeting(s)], EPS_RAW4.[Day_Meeting(s)], 
    EPS_RAW4.[Moderation(s)], EPS_RAW4.[Night_Moderation(s)], EPS_RAW4.[Day_Moderation(s)], 
    EPS_RAW4.[New_Hire_Training(s)], EPS_RAW4.[Night_New_Hire_Training(s)], EPS_RAW4.[Day_New_Hire_Training(s)], 
    EPS_RAW4.[Not_Working_Yet(s)], EPS_RAW4.[Night_Not_Working_Yet(s)], EPS_RAW4.[Day_Not_Working_Yet(s)], 
    EPS_RAW4.[Payment_Processing(s)], EPS_RAW4.[Night_Payment_Processing(s)], EPS_RAW4.[Day_Payment_Processing(s)], 
    EPS_RAW4.[Personal_Time(s)], EPS_RAW4.[Night_Personal_Time(s)], EPS_RAW4.[Day_Personal_Time(s)], 
    EPS_RAW4.[Picklist_off_Phone(s)], EPS_RAW4.[Night_Picklist_off_Phone(s)], EPS_RAW4.[Day_Picklist_off_Phone(s)], 
    EPS_RAW4.[Project(s)], EPS_RAW4.[Night_Project(s)], EPS_RAW4.[Day_Project(s)], 
    EPS_RAW4.[RONA(s)], EPS_RAW4.[Night_RONA(s)], EPS_RAW4.[Day_RONA(s)], 
    EPS_RAW4.[Ready_Talking(s)], EPS_RAW4.[Night_Ready_Talking(s)], EPS_RAW4.[Day_Ready_Talking(s)], 
    EPS_RAW4.[Special_Task(s)], EPS_RAW4.[Night_Special_Task(s)], EPS_RAW4.[Day_Special_Task(s)], 
    EPS_RAW4.[Technical_Problems(s)], EPS_RAW4.[Night_Technical_Problems(s)], EPS_RAW4.[Day_Technical_Problems(s)], 
    EPS_RAW4.[Training(s)], EPS_RAW4.[Night_Training(s)], EPS_RAW4.[Day_Training(s)], 
    EPS_RAW4.[Unscheduled_Picklist(s)], EPS_RAW4.[Night_Unscheduled_Picklist(s)], EPS_RAW4.[Day_Unscheduled_Picklist(s)], 
    EPS_RAW4.[Work_Council(s)], EPS_RAW4.[Night_Work_Council(s)], EPS_RAW4.[Day_Work_Council(s)], EPS_RAW4.[On_Contact_Time(s)], EPS_RAW4.[Night_On_Contact_Time(s)], EPS_RAW4.[Day_On_Contact_Time(s)],
    COALESCE(Target_LOB_RAW.[Overall CPH tar],                 Target_LOBGROUP_RAW.[Overall CPH tar])                  as [Overall CPH tar],                  -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Phone CPH tar],                   Target_LOBGROUP_RAW.[Phone CPH tar])                    as [Phone CPH tar],                    -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Non Phone CPH tar],               Target_LOBGROUP_RAW.[Non Phone CPH tar])                as [Non Phone CPH tar],                -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Quality - Customer Impact tar],   Target_LOBGROUP_RAW.[Quality - Customer Impact tar])    as [Quality - Customer Impact tar],    -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Quality - Business Impact tar],   Target_LOBGROUP_RAW.[Quality - Business Impact tar])    as [Quality - Business Impact tar],    -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Quality - Compliance Impact tar], Target_LOBGROUP_RAW.[Quality - Compliance Impact tar])  as [Quality - Compliance Impact tar],  -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Quality - Overall tar],           Target_LOBGROUP_RAW.[Quality - Overall tar])            as [Quality - Overall tar],            -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[AHT Phone tar],                   Target_LOBGROUP_RAW.[AHT Phone tar])                    as [AHT Phone tar],                    -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[AHT Non-phone tar],               Target_LOBGROUP_RAW.[AHT Non-phone tar])                as [AHT Non-phone tar],                -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[AHT Overall tar],                 Target_LOBGROUP_RAW.[AHT Overall tar])                  as [AHT Overall tar],                  -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Hold (phone) tar],                Target_LOBGROUP_RAW.[Hold (phone) tar])                 as [Hold (phone) tar],                 -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[AACW (phone) tar],                Target_LOBGROUP_RAW.[AACW (phone) tar])                 as [AACW (phone) tar],                 -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Avg Talk Time tar],               Target_LOBGROUP_RAW.[Avg Talk Time tar])                as [Avg Talk Time tar],                -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Phone CSAT tar],                  Target_LOBGROUP_RAW.[Phone CSAT tar])                   as [Phone CSAT tar],                   -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Non phone CSAT tar],              Target_LOBGROUP_RAW.[Non phone CSAT tar])               as [Non phone CSAT tar],               -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Overall CSAT tar],                Target_LOBGROUP_RAW.[Overall CSAT tar])                 as [Overall CSAT tar],                 -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[PSAT tar],                        Target_LOBGROUP_RAW.[PSAT tar])                         as [PSAT tar],                         -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[PSAT Vietnamese tar],             Target_LOBGROUP_RAW.[PSAT Vietnamese tar])              as [PSAT Vietnamese tar],              -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[PSAT English (American) tar],     Target_LOBGROUP_RAW.[PSAT English (American) tar])      as [PSAT English (American) tar],      -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[PSAT English (Great Britain) tar],Target_LOBGROUP_RAW.[PSAT English (Great Britain) tar]) as [PSAT English (Great Britain) tar], -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[CSAT Reso tar],                   Target_LOBGROUP_RAW.[CSAT Reso tar])                    as [CSAT Reso tar],                    -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Quality - personalization tar],   Target_LOBGROUP_RAW.[Quality - personalization tar])    as [Quality - personalization tar],    -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Quality - proactivity tar],       Target_LOBGROUP_RAW.[Quality - proactivity tar])        as [Quality - proactivity tar],        -- combine Tar_LOB & Tar_LOBGROUP
    COALESCE(Target_LOB_RAW.[Quality - resolution tar],        Target_LOBGROUP_RAW.[Quality - resolution tar])         as [Quality - resolution tar],         -- combine Tar_LOB & Tar_LOBGROUP
    -- Setup [ScheduleHours(H)]
    CASE WHEN CHARINDEX('-', ROSTER_RAW.[Shift]) = 5 THEN 7.50 WHEN ROSTER_RAW.[Shift] IN ('HAL','HSL') THEN 3.75 ELSE 0 END AS [ScheduleHours(H)],
    -- Setup [IO_Standard(H)]
    CASE WHEN CHARINDEX('-', ROSTER_RAW.[Shift]) = 5 THEN 8 WHEN ROSTER_RAW.[Shift] IN ('HAL','HSL') THEN 4 ELSE 0 END AS [IO_Standard(H)],
    -- Setup [IO_Standard_ExcluBreak(H)]
    CASE WHEN CHARINDEX('-', ROSTER_RAW.[Shift]) = 5 THEN 7.5 WHEN ROSTER_RAW.[Shift] IN ('HAL','HSL') THEN 3.75 ELSE 0 END AS [IO_Standard_ExcluBreak(H)],
    -- Setup [SchedLeave(H)]
    CASE WHEN ROSTER_RAW.[Shift] IN ('AL','UPL','CO','VGH') THEN 7.50 WHEN ROSTER_RAW.[Shift] IN ('HAL','HSL') THEN 3.75 ELSE 0 END AS [SchedLeave(H)],
    -- Setup [SchedUPL(H)]
    CASE WHEN ROSTER_RAW.[Shift] IN ('UPL') THEN 7.50 WHEN ROSTER_RAW.[Shift] IN ('HSL') THEN 3.75 ELSE 0 END AS [SchedUPL(H)],
    ROSTER_RAW.[Site], CSAT_CMB_RAW2.[Csat Score(VI-CSG Phone)], CSAT_CMB_RAW2.[Csat Survey(VI-CSG Phone)], CSAT_CMB_RAW2.[Csat Score(VI-CSG NonPhone)], CSAT_CMB_RAW2.[Csat Survey(VI-CSG NonPhone)], 
    CSAT_CMB_RAW2.[Psat_survey_VIPhone], CSAT_CMB_RAW2.[Psat_Score_VIPhone], CSAT_CMB_RAW2.[Psat_survey_VINonPhone], CSAT_CMB_RAW2.[Psat_Score_VINonPhone], CSAT_CMB_RAW2.[Psat_survey(UB)], CSAT_CMB_RAW2.[Psat_Score(UB)], 
    CSAT_CMB_RAW2.[Psat Score(EN)], CSAT_CMB_RAW2.[Psat Survey(EN)], CSAT_CMB_RAW2.[Psat Score(EN Phone)], CSAT_CMB_RAW2.[Psat Survey(EN Phone)], CSAT_CMB_RAW2.[Psat Score(EN NonPhone)], CSAT_CMB_RAW2.[Psat Survey(EN NonPhone)],
    ROSTER_RAW.[Production_Start_Date]
    FROM ROSTER_RAW
    LEFT JOIN PremHday_RAW ON PremHday_RAW.[Date] = ROSTER_RAW.[Date]
    LEFT JOIN RAMCO_RAW ON RAMCO_RAW.[EID] = ROSTER_RAW.[Emp ID] AND RAMCO_RAW.[Date] = ROSTER_RAW.[Date]
    LEFT JOIN ROSTER_Pre1_RAW ON ROSTER_Pre1_RAW.[Date-1] = Dateadd(day, -1, ROSTER_RAW.[Date]) AND ROSTER_Pre1_RAW.[Emp ID] = ROSTER_RAW.[Emp ID]
    LEFT JOIN RAMCO_RAW_Pre1 ON ROSTER_RAW.[Emp ID] = RAMCO_RAW_Pre1.[EID] AND Dateadd(day, -1, ROSTER_RAW.[Date]) = RAMCO_RAW_Pre1.[Date]
    LEFT JOIN RAMCO_RAW_Pre2 ON ROSTER_RAW.[Emp ID] = RAMCO_RAW_Pre2.[EID] AND Dateadd(day, -2, ROSTER_RAW.[Date]) = RAMCO_RAW_Pre2.[Date]
    LEFT JOIN RAMCO_RAW_Pre3 ON ROSTER_RAW.[Emp ID] = RAMCO_RAW_Pre3.[EID] AND Dateadd(day, -3, ROSTER_RAW.[Date]) = RAMCO_RAW_Pre3.[Date]
    LEFT JOIN RAMCO_RAW_Pre4 ON ROSTER_RAW.[Emp ID] = RAMCO_RAW_Pre4.[EID] AND Dateadd(day, -4, ROSTER_RAW.[Date]) = RAMCO_RAW_Pre4.[Date]
    LEFT JOIN RAMCO_RAW_Pre5 ON ROSTER_RAW.[Emp ID] = RAMCO_RAW_Pre5.[EID] AND Dateadd(day, -5, ROSTER_RAW.[Date]) = RAMCO_RAW_Pre5.[Date]
    LEFT JOIN RAMCO_RAW_Pre6 ON ROSTER_RAW.[Emp ID] = RAMCO_RAW_Pre6.[EID] AND Dateadd(day, -6, ROSTER_RAW.[Date]) = RAMCO_RAW_Pre6.[Date]
    LEFT JOIN EPS_RAW4 ON EPS_RAW4.[Date] = ROSTER_RAW.[Date] AND ROSTER_RAW.[Emp ID] = EPS_RAW4.[Employee_ID]
    LEFT JOIN LogoutCount_RAW ON ROSTER_RAW.[Date] = LogoutCount_RAW.[Date] AND ROSTER_RAW.[TED Name] = LogoutCount_RAW.[TED_Name]
    LEFT JOIN ExceptionReq_RAW ON ROSTER_RAW.[Date] = ExceptionReq_RAW.[Date] AND ROSTER_RAW.[Emp ID] = ExceptionReq_RAW.[Emp ID]
    LEFT JOIN RegisteredOT_RAW ON ROSTER_RAW.[Date] = RegisteredOT_RAW.[Date] AND ROSTER_RAW.[Emp ID] = RegisteredOT_RAW.[Emp ID]
    LEFT JOIN OTRAMCO_RAW ON ROSTER_RAW.[Date] = OTRAMCO_RAW.[Date] AND ROSTER_RAW.[Emp ID] = OTRAMCO_RAW.[EID]
    LEFT JOIN RONA_RAW2 ON ROSTER_RAW.[Date] = RONA_RAW2.[Session Date] AND ROSTER_RAW.[Emp ID] = RONA_RAW2.[Employee_ID]
    LEFT JOIN CUIC_RAW2 ON ROSTER_RAW.[Date] = CUIC_RAW2.[Session Date] AND ROSTER_RAW.[Emp ID] = CUIC_RAW2.[Employee_ID]
    LEFT JOIN AHT_RAW ON ROSTER_RAW.[Date] = AHT_RAW.[Date] AND ROSTER_RAW.[Emp ID] = AHT_RAW.[Employee_ID]
    FULL JOIN CSAT_CMB_RAW2 ON ROSTER_RAW.[Date] = CSAT_CMB_RAW2.[Date] AND ROSTER_RAW.[Emp ID] = CSAT_CMB_RAW2.[Employee_ID]
    LEFT JOIN Quality_RAW ON ROSTER_RAW.[Date] = Quality_RAW.[Date] AND ROSTER_RAW.[Emp ID] = Quality_RAW.[Employee_ID]
    LEFT JOIN WpSummary_RAW ON ROSTER_RAW.[Date] = WpSummary_RAW.[Date] AND ROSTER_RAW.[Emp ID] = WpSummary_RAW.[Employee_ID]
    LEFT JOIN Target_LOB_RAW ON  ROSTER_RAW.[Week_num] = Target_LOB_RAW.[Week] AND ROSTER_RAW.[Tenure days] = Target_LOB_RAW.[Tenure days] AND ROSTER_RAW.[LOB] = Target_LOB_RAW.[LOB]
    LEFT JOIN Target_LOBGROUP_RAW ON  ROSTER_RAW.[Week_num] = Target_LOBGROUP_RAW.[Week] AND ROSTER_RAW.[Tenure days] = Target_LOBGROUP_RAW.[Tenure days] AND ROSTER_RAW.[LOB Group] = Target_LOBGROUP_RAW.[LOB Group]
    ),
    -- Create EEAAO 2 (Add: Final Prepare)
    EEAAO_RAW2 AS (
    SELECT
    /*001 - ROSTER_RAW*/ EEAAO_RAW.[YEAR],
    /*002 - ROSTER_RAW*/ EEAAO_RAW.[MONTH],
    /*003 - ROSTER_RAW*/ EEAAO_RAW.[Date],
    /*004 - ROSTER_RAW*/ EEAAO_RAW.[Week_num],
    /*005 - ROSTER_RAW*/ EEAAO_RAW.[Week_day],
    /*006 - ROSTER_RAW*/ EEAAO_RAW.[DPE_ID],
    /*007 - ROSTER_RAW*/ EEAAO_RAW.[DPE_Name],
    /*008 - ROSTER_RAW*/ EEAAO_RAW.[OM_ID],
    /*009 - ROSTER_RAW*/ EEAAO_RAW.[OM_Name],
    /*010 - ROSTER_RAW*/ EEAAO_RAW.[TL_ID],
    /*011 - ROSTER_RAW*/ EEAAO_RAW.[TL_Name],
    /*012 - ROSTER_RAW*/ EEAAO_RAW.[Emp ID],
    /*013 - ROSTER_RAW*/ EEAAO_RAW.[Emp_Name],
    /*014 - ROSTER_RAW*/ EEAAO_RAW.[Work Type],
    /*015 - ROSTER_RAW*/ EEAAO_RAW.[Wave],
    /*016 - ROSTER_RAW*/ EEAAO_RAW.[Booking Login ID],
    /*017 - ROSTER_RAW*/ EEAAO_RAW.[TED Name],
    /*018 - ROSTER_RAW*/ EEAAO_RAW.[cnx_email],
    /*019 - ROSTER_RAW*/ EEAAO_RAW.[Booking Email],
    /*020 - ROSTER_RAW*/ EEAAO_RAW.[CUIC Name],
    /*021 - ROSTER_RAW*/ EEAAO_RAW.[PST_Start_Date],
    /*022 - ROSTER_RAW*/ EEAAO_RAW.[Termination/Transfer],
    /*023 - Staff_RAW*/ EEAAO_RAW.[Tenure],
    /*024 - Staff_RAW*/ EEAAO_RAW.[Tenure days],
    /*025 - ROSTER_RAW*/ EEAAO_RAW.[LOB],
    /*026 - ROSTER_RAW*/ EEAAO_RAW.[LOB Group],
    /*027 - PremHday_RAW*/ EEAAO_RAW.[Holiday],
    /*028 - RAMCO_RAW*/ EEAAO_RAW.[Ramco_Code],
    /*029 - ROSTER_RAW*/ EEAAO_RAW.[Shift],
    /*030 - ROSTER_RAW*/ EEAAO_RAW.[Original_Shift],
    /*031 - ROSTER_RAW*/ EEAAO_RAW.[week_shift],
    /*032 - ROSTER_RAW*/ EEAAO_RAW.[week_off],
    /*033 - ROSTER_RAW*/ EEAAO_RAW.[Shift_definition],
    /*034 - ROSTER_RAW*/ EEAAO_RAW.[Shift_type],
    /*035 - ROSTER_RAW+RAMCO_RAW*/ EEAAO_RAW.[ATD_Mismatch],
    /*036 - ROSTER_RAW*/ EEAAO_RAW.[Gap_Shift],
    /*037 - ROSTER_RAW+RAMCO_RAW*/ EEAAO_RAW.[PO_Count(MTD)],
    /*038 - ROSTER_RAW+RAMCO_RAW*/ SUM(Case when (Case when EEAAO_RAW.[Ramco_Code] = 'PO' then 1 Else 0 End) = 1 Then EEAAO_RAW.[Approve OT(s)] Else 0 End) OVER (partition by EEAAO_RAW.[YEAR],EEAAO_RAW.[MONTH],EEAAO_RAW.[Emp ID] order by EEAAO_RAW.[Date]) AS [PO_Dur(MTD)],
    /*039 - ROSTER_RAW+RAMCO_RAW*/ Sum(Case when EEAAO_RAW.[Ramco_Code] <> 'PO' then EEAAO_RAW.[Approve OT(s)] Else 0 End) OVER (partition by EEAAO_RAW.[YEAR],EEAAO_RAW.[MONTH],EEAAO_RAW.[Emp ID] order by EEAAO_RAW.[Date]) AS [OT_Dur(MTD)],
    /*040 - ROSTER_RAW+RAMCO_RAW*/ Case when EEAAO_RAW.[Approve OT(s)] < EEAAO_RAW.[OT_Registered(s)] then 1 Else 0 End AS [OvertimeSufficient],
    /*041 - ROSTER_RAW+RAMCO_RAW*/ Case when EEAAO_RAW.[Ramco_Code] = 'PR' and EEAAO_RAW.[Approve OT(s)] > 14400 Then 1 when EEAAO_RAW.[Ramco_Code] = 'PO' and EEAAO_RAW.[Approve OT(s)] > 28800 Then 1 Else 0 End AS [OvertimeOverLimit],
    /*042 - RAMCO_RAW*/ EEAAO_RAW.[PR_Count(MTD)],
    /*043 - RAMCO_RAW*/ EEAAO_RAW.[OverConsecutive],
    /*044 - EPS_RAW4*/ EEAAO_RAW.[Login],
    /*045 - EPS_RAW4*/ EEAAO_RAW.[Logout],
    /*046 - LogoutCount*/ EEAAO_RAW.[Logout_Count],
    /*047 - EPS_RAW4*/ EEAAO_RAW.[Late-Soon],
    /*048 - EPS_RAW4+RAMCO_RAW*/ EEAAO_RAW.[PR<8.75],
    /*049 - EPS_RAW4+ROSTER_RAW*/ EEAAO_RAW.[LoggedInOnOffDay],
    /*050 - RegisteredOT_RAW*/ EEAAO_RAW.[OT_Registered(s)],
    /*051 - RegisteredOT_RAW*/ EEAAO_RAW.[OT_Registered_Type],
    /*052 - EPS_RAW+RegisteredOT_RAW*/ EEAAO_RAW.[Approve OT(s)],
    /*053 - OTRAMCO_RAW*/ EEAAO_RAW.[OT_Ramco(s)],
    /*054 - OTRAMCO_RAW*/ EEAAO_RAW.[PH_Ramco(s)],
    /*055 - OTRAMCO_RAW*/ EEAAO_RAW.[NSA_Ramco(s)],
    /*056 - EPS_RAW4*/ EEAAO_RAW.[NotLoggedOutAfterShift],
    /*057 - EPS_RAW4*/ EEAAO_RAW.[LoggedInBeforeShift],
    /*058 - EPS_RAW4*/ EEAAO_RAW.[LowPerf],
    /*059 - ExceptionReq_RAW*/ EEAAO_RAW.[ExceptionReq(s)],
    /*060 - RONA_RAW*/ EEAAO_RAW.[#RONA],
    /*061 - CUIC_RAW*/ EEAAO_RAW.[AgentAvailTime(s)],
    /*062 - CUIC_RAW*/ EEAAO_RAW.[CUICLoggedTime(s)],
    /*063 - EPS_RAW4*/ EEAAO_RAW.[Productive(s)],
    /*064 - EPS_RAW4*/ EEAAO_RAW.[Night_Productive(s)],
    /*065 - EPS_RAW4*/ EEAAO_RAW.[Day_Productive(s)],
    /*066 - EPS_RAW4*/ EEAAO_RAW.[Downtime(s)],
    /*067 - EPS_RAW4*/ EEAAO_RAW.[Night_Downtime(s)],
    /*068 - EPS_RAW4*/ EEAAO_RAW.[Day_Downtime(s)],
    /*069 - EPS_RAW4*/ EEAAO_RAW.[Delivery(s)],
    /*070 - EPS_RAW4*/ EEAAO_RAW.[Night_Delivery(s)],
    /*071 - EPS_RAW4*/ EEAAO_RAW.[Day_Delivery(s)],
    /*072 - AHT_RAW*/ EEAAO_RAW.[Total_IB(s)],
    /*073 - AHT_RAW*/ EEAAO_RAW.[Overall_AHT_Time],
    /*074 - AHT_RAW*/ EEAAO_RAW.[Overall_AHT_Count],
    /*075 - AHT_RAW*/ EEAAO_RAW.[AHT_Phone_time(s)],
    /*076 - AHT_RAW*/ EEAAO_RAW.[AHT_Phone_Count],
    /*077 - AHT_RAW*/ EEAAO_RAW.[AHT_NonPhone_time(s)],
    /*078 - AHT_RAW*/ EEAAO_RAW.[AHT_NonPhone_Count],
    /*079 - AHT_RAW*/ EEAAO_RAW.[Talk_Time(s)],
    /*080 - AHT_RAW*/ EEAAO_RAW.[Talk_Count],
    /*081 - AHT_RAW*/ EEAAO_RAW.[Wrap_Time(s)],
    /*082 - AHT_RAW*/ EEAAO_RAW.[Wrap_Count],
    /*083 - AHT_RAW*/ EEAAO_RAW.[Hold_Time(s)],
    /*084 - AHT_RAW*/ EEAAO_RAW.[Hold_Count],
    /*085 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Phone_CSAT_TP],
    /*086 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Phone_Survey_TP],
    /*087 - CSAT_CMB_RAW2*/ EEAAO_RAW.[NonPhone_CSAT_TP],
    /*088 - CSAT_CMB_RAW2*/ EEAAO_RAW.[NonPhone_Survey_TP],
    /*089 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Phone_CSAT_RS],
    /*090 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Phone_Survey_RS],
    /*091 - CSAT_CMB_RAW2*/ EEAAO_RAW.[NonPhone_CSAT_RS],
    /*092 - CSAT_CMB_RAW2*/ EEAAO_RAW.[NonPhone_Survey_RS],
    /*093 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Phone_CSAT],
    /*094 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Phone_Survey],
    /*095 - CSAT_CMB_RAW2*/ EEAAO_RAW.[NonPhone_CSAT],
    /*096 - CSAT_CMB_RAW2*/ EEAAO_RAW.[NonPhone_Survey],
    /*097 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Score],
    /*098 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Survey],
    /*099 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Score(UB)],
    /*100 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Survey(UB)],
    /*101 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Score(EN)],
    /*102 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Survey(EN)],
    /*103 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Score(XU)],
    /*104 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Survey(XU)],
    /*105 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Score(VI-CSG)],
    /*106 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Survey(VI-CSG)],
    /*107 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Score(VI-CSG Overall)],
    /*108 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Survey(VI-CSG Overall)],
    /*109 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_survey],
    /*110 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_Score],
    /*111 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_survey(VN)],
    /*112 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_Score(VN)],
    /*113 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_survey(Ame)],
    /*114 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_Score(Ame)],
    /*115 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_survey(Bri)],
    /*116 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_Score(Bri)],
    /*117 - Quality_RAW*/ EEAAO_RAW.[customer_score],
    /*118 - Quality_RAW*/ EEAAO_RAW.[customer_weight],
    /*119 - Quality_RAW*/ EEAAO_RAW.[business_score],
    /*120 - Quality_RAW*/ EEAAO_RAW.[business_weight],
    /*121 - Quality_RAW*/ EEAAO_RAW.[compliance_score],
    /*122 - Quality_RAW*/ EEAAO_RAW.[compliance_weight],
    /*123 - Quality_RAW*/ EEAAO_RAW.[personalization_score], 
    /*124 - Quality_RAW*/ EEAAO_RAW.[personalization_weight], 
    /*125 - Quality_RAW*/ EEAAO_RAW.[proactivity_score], 
    /*126 - Quality_RAW*/ EEAAO_RAW.[proactivity_weight], 
    /*127 - Quality_RAW*/ EEAAO_RAW.[resolution_score], 
    /*128 - Quality_RAW*/ EEAAO_RAW.[resolution_weight],
    /*129 - WpSummary_RAW*/ EEAAO_RAW.[Total Ploted(s)],
    /*130 - WpSummary_RAW*/ EEAAO_RAW.[Plotted Productive(s)],
    /*131 - WpSummary_RAW*/ EEAAO_RAW.[Plotted Downtime(s)],
    /*132 - WpSummary_RAW*/ EEAAO_RAW.[Plotted Phone(s)],
    /*133 - WpSummary_RAW*/ EEAAO_RAW.[Plotted Picklist(s)],
    /*134 - WpSummary_RAW*/ EEAAO_RAW.[Break_Offline Ploted(s)],
    /*135 - WpSummary_RAW*/ EEAAO_RAW.[Lunch Ploted(s)],
    /*136 - WpSummary_RAW*/ EEAAO_RAW.[Coaching Ploted(s)],
    /*137 - WpSummary_RAW*/ EEAAO_RAW.[Team_Meeting Ploted(s)],
    /*138 - WpSummary_RAW*/ EEAAO_RAW.[Break Ploted(s)],
    /*139 - WpSummary_RAW*/ EEAAO_RAW.[Training Ploted(s)],
    /*140 - WpSummary_RAW*/ EEAAO_RAW.[Training_Offline Ploted(s)],
    /*141 - WpSummary_RAW*/ EEAAO_RAW.[Termination Ploted(s)],
    /*142 - ROSTER_RAW*/ EEAAO_RAW.[Attendance(s)],
    /*143 - ROSTER_RAW*/ ISNULL(EEAAO_RAW.[ScheduleSeconds(s)],0) + ISNULL(EEAAO_RAW.[OT_Registered(s)],0) AS [ScheduleSeconds(s)],
    /*144 - EPS_RAW4*/ EEAAO_RAW.[StaffTime(s)],
    /*145 - EPS_RAW4*/ EEAAO_RAW.[Night_StaffTime(s)],
    /*146 - EPS_RAW4*/ EEAAO_RAW.[Day_StaffTime(s)],
    /*147 - EPS_RAW4*/ EEAAO_RAW.[Break(s)],
    /*148 - EPS_RAW4*/ EEAAO_RAW.[Night_Break(s)],
    /*149 - EPS_RAW4*/ EEAAO_RAW.[Day_Break(s)],
    /*150 - EPS_RAW4*/ EEAAO_RAW.[Global_Support(s)],
    /*151 - EPS_RAW4*/ EEAAO_RAW.[Night_Global_Support(s)],
    /*152 - EPS_RAW4*/ EEAAO_RAW.[Day_Global_Support(s)],
    /*153 - EPS_RAW4*/ EEAAO_RAW.[Loaner(s)],
    /*154 - EPS_RAW4*/ EEAAO_RAW.[Night_Loaner(s)],
    /*155 - EPS_RAW4*/ EEAAO_RAW.[Day_Loaner(s)],
    /*156 - EPS_RAW4*/ EEAAO_RAW.[Lunch(s)],
    /*157 - EPS_RAW4*/ EEAAO_RAW.[Night_Lunch(s)],
    /*158 - EPS_RAW4*/ EEAAO_RAW.[Day_Lunch(s)],
    /*159 - EPS_RAW4*/ EEAAO_RAW.[Mass_Issue(s)],
    /*160 - EPS_RAW4*/ EEAAO_RAW.[Night_Mass_Issue(s)],
    /*161 - EPS_RAW4*/ EEAAO_RAW.[Day_Mass_Issue(s)],
    /*162 - EPS_RAW4*/ EEAAO_RAW.[Meeting(s)],
    /*163 - EPS_RAW4*/ EEAAO_RAW.[Night_Meeting(s)],
    /*164 - EPS_RAW4*/ EEAAO_RAW.[Day_Meeting(s)],
    /*165 - EPS_RAW4*/ EEAAO_RAW.[Moderation(s)],
    /*166 - EPS_RAW4*/ EEAAO_RAW.[Night_Moderation(s)],
    /*167 - EPS_RAW4*/ EEAAO_RAW.[Day_Moderation(s)],
    /*168 - EPS_RAW4*/ EEAAO_RAW.[New_Hire_Training(s)],
    /*169 - EPS_RAW4*/ EEAAO_RAW.[Night_New_Hire_Training(s)],
    /*170 - EPS_RAW4*/ EEAAO_RAW.[Day_New_Hire_Training(s)],
    /*171 - EPS_RAW4*/ EEAAO_RAW.[Not_Working_Yet(s)],
    /*172 - EPS_RAW4*/ EEAAO_RAW.[Night_Not_Working_Yet(s)],
    /*173 - EPS_RAW4*/ EEAAO_RAW.[Day_Not_Working_Yet(s)],
    /*174 - EPS_RAW4*/ EEAAO_RAW.[Payment_Processing(s)],
    /*175 - EPS_RAW4*/ EEAAO_RAW.[Night_Payment_Processing(s)],
    /*176 - EPS_RAW4*/ EEAAO_RAW.[Day_Payment_Processing(s)],
    /*177 - EPS_RAW4*/ EEAAO_RAW.[Personal_Time(s)],
    /*178 - EPS_RAW4*/ EEAAO_RAW.[Night_Personal_Time(s)],
    /*179 - EPS_RAW4*/ EEAAO_RAW.[Day_Personal_Time(s)],
    /*180 - EPS_RAW4*/ EEAAO_RAW.[Picklist_off_Phone(s)],
    /*181 - EPS_RAW4*/ EEAAO_RAW.[Night_Picklist_off_Phone(s)],
    /*182 - EPS_RAW4*/ EEAAO_RAW.[Day_Picklist_off_Phone(s)],
    /*183 - EPS_RAW4*/ EEAAO_RAW.[Project(s)],
    /*184 - EPS_RAW4*/ EEAAO_RAW.[Night_Project(s)],
    /*185 - EPS_RAW4*/ EEAAO_RAW.[Day_Project(s)],
    /*186 - EPS_RAW4*/ EEAAO_RAW.[RONA(s)],
    /*187 - EPS_RAW4*/ EEAAO_RAW.[Night_RONA(s)],
    /*188 - EPS_RAW4*/ EEAAO_RAW.[Day_RONA(s)],
    /*189 - EPS_RAW4*/ EEAAO_RAW.[Ready_Talking(s)],
    /*190 - EPS_RAW4*/ EEAAO_RAW.[Night_Ready_Talking(s)],
    /*191 - EPS_RAW4*/ EEAAO_RAW.[Day_Ready_Talking(s)],
    /*192 - EPS_RAW4*/ EEAAO_RAW.[Special_Task(s)],
    /*193 - EPS_RAW4*/ EEAAO_RAW.[Night_Special_Task(s)],
    /*194 - EPS_RAW4*/ EEAAO_RAW.[Day_Special_Task(s)],
    /*195 - EPS_RAW4*/ EEAAO_RAW.[Technical_Problems(s)],
    /*196 - EPS_RAW4*/ EEAAO_RAW.[Night_Technical_Problems(s)],
    /*197 - EPS_RAW4*/ EEAAO_RAW.[Day_Technical_Problems(s)],
    /*198 - EPS_RAW4*/ EEAAO_RAW.[Training(s)],
    /*199 - EPS_RAW4*/ EEAAO_RAW.[Night_Training(s)],
    /*200 - EPS_RAW4*/ EEAAO_RAW.[Day_Training(s)],
    /*201 - EPS_RAW4*/ EEAAO_RAW.[Unscheduled_Picklist(s)],
    /*202 - EPS_RAW4*/ EEAAO_RAW.[Night_Unscheduled_Picklist(s)],
    /*203 - EPS_RAW4*/ EEAAO_RAW.[Day_Unscheduled_Picklist(s)],
    /*204 - EPS_RAW4*/ EEAAO_RAW.[Work_Council(s)],
    /*205 - EPS_RAW4*/ EEAAO_RAW.[Night_Work_Council(s)],
    /*206 - EPS_RAW4*/ EEAAO_RAW.[Day_Work_Council(s)],
    /*207 - Target*/ EEAAO_RAW.[Overall CPH tar],
    /*208 - Target*/ EEAAO_RAW.[Phone CPH tar],
    /*209 - Target*/ EEAAO_RAW.[Non Phone CPH tar],
    /*210 - Target*/ EEAAO_RAW.[Quality - Customer Impact tar],
    /*211 - Target*/ EEAAO_RAW.[Quality - Business Impact tar],
    /*212 - Target*/ EEAAO_RAW.[Quality - Compliance Impact tar],
    /*213 - Target*/ EEAAO_RAW.[Quality - Overall tar],
    /*214 - Target*/ EEAAO_RAW.[AHT Phone tar],
    /*215 - Target*/ EEAAO_RAW.[AHT Non-phone tar],
    /*216 - Target*/ EEAAO_RAW.[AHT Overall tar],
    /*217 - Target*/ EEAAO_RAW.[Hold (phone) tar],
    /*218 - Target*/ EEAAO_RAW.[AACW (phone) tar],
    /*219 - Target*/ EEAAO_RAW.[Avg Talk Time tar],
    /*220 - Target*/ EEAAO_RAW.[Phone CSAT tar],
    /*221 - Target*/ EEAAO_RAW.[Non phone CSAT tar],
    /*222 - Target*/ EEAAO_RAW.[Overall CSAT tar],
    /*223 - Target*/ EEAAO_RAW.[PSAT tar],
    /*224 - Target*/ EEAAO_RAW.[PSAT Vietnamese tar],
    /*225 - Target*/ EEAAO_RAW.[PSAT English (American) tar],
    /*226 - Target*/ EEAAO_RAW.[PSAT English (Great Britain) tar],
    /*227 - Target*/ EEAAO_RAW.[CSAT Reso tar],
    /*228 - Target*/ [Quality - personalization tar],
    /*229 - Target*/ [Quality - proactivity tar],
    /*230 - Target*/ [Quality - resolution tar],
    /*231 - ROSTER_RAW*/ EEAAO_RAW.[ScheduleHours(H)],
    /*232 - ROSTER_RAW*/ EEAAO_RAW.[IO_Standard(H)],
    /*233 - ROSTER_RAW*/ EEAAO_RAW.[IO_Standard_ExcluBreak(H)],
    /*234 - ROSTER_RAW*/ EEAAO_RAW.[SchedLeave(H)],
    /*235 - ROSTER_RAW*/ EEAAO_RAW.[SchedUPL(H)],
    /*236 - ROSTER_RAW*/ EEAAO_RAW.[Site],
    /*237 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Score(VI-CSG Phone)], 
    /*238 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Survey(VI-CSG Phone)], 
    /*239 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Score(VI-CSG NonPhone)], 
    /*240 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Csat Survey(VI-CSG NonPhone)], 
    /*241 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_survey_VIPhone], 
    /*242 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_Score_VIPhone], 
    /*243 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_survey_VINonPhone], 
    /*244 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_Score_VINonPhone], 
    /*245 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_survey(UB)], 
    /*246 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat_Score(UB)], 
    /*247 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat Score(EN)], 
    /*248 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat Survey(EN)],
    /*249 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat Score(EN Phone)],
    /*250 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat Survey(EN Phone)],
    /*251 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat Score(EN NonPhone)],
    /*252 - CSAT_CMB_RAW2*/ EEAAO_RAW.[Psat Survey(EN NonPhone)],
    /*253 - ROSTER_RAW*/ EEAAO_RAW.[Production_Start_Date],
    /*254 - EPS_RAW4*/ EEAAO_RAW.[On_Contact_Time(s)],
    /*255 - EPS_RAW4*/ EEAAO_RAW.[Night_On_Contact_Time(s)],
    /*256 - EPS_RAW4*/ EEAAO_RAW.[Day_On_Contact_Time(s)],
    /*257 - AHT_RAW*/ EEAAO_RAW.[LC_Count], 
    /*258 - AHT_RAW*/ EEAAO_RAW.[LC_Handling(s)], 
    /*259 - AHT_RAW*/ EEAAO_RAW.[LC_ACW(s)], 
    /*260 - AHT_RAW*/ EEAAO_RAW.[LC_Hold(s)], 
    /*261 - AHT_RAW*/ EEAAO_RAW.[LC_Talk(s)],
    /*262 - CSAT_CMB_RAW2*/ EEAAO_RAW.[LC_CSAT],
    /*263 - CSAT_CMB_RAW2*/ EEAAO_RAW.[LC_Survey]
    FROM EEAAO_RAW
    )


/*                                                           
----------------------------------------------------------------------------------------------------------------------------------
--                                           ^                             ^                                                    --
--                                           |        IMPORT CODE HERE     |                                                    --
--                                           |                             |                                                    --
----------------------------------------------------------------------------------------------------------------------------------
*/
    INSERT INTO BCOM.EEAAO (  -- Insert data to BCOM.EEAAO
    [YEAR], [MONTH], [Date], [Week_num], [Week_day], [DPE_ID], [DPE_Name], [OM_ID], [OM_Name], [TL_ID], [TL_Name], [Emp ID], [Emp_Name], [Work Type], [Wave], [Booking Login ID], [TED Name], [cnx_email], [Booking Email], [CUIC Name], 
    [PST_Start_Date], [Termination/Transfer], [Tenure], [Tenure days], [LOB], [LOB Group], [Holiday], [Ramco_Code], [Shift], [Original_Shift], [week_shift], [week_off], [Shift_definition], [Shift_type], [ATD_Mismatch], [Gap_Shift], 
    [PO_Count(MTD)], [PO_Dur(MTD)], [OT_Dur(MTD)], [OvertimeSufficient], [OvertimeOverLimit], [PR_Count(MTD)], [OverConsecutive], [Login], [Logout], [Logout_Count], [Late-Soon], [PR<8.75], [LoggedInOnOffDay], [OT_Registered(s)], 
    [OT_Registered_Type], [Approve OT(s)], [OT_Ramco(s)], [PH_Ramco(s)], [NSA_Ramco(s)], [NotLoggedOutAfterShift], [LoggedInBeforeShift], [LowPerf], [ExceptionReq(s)], [#RONA], [AgentAvailTime(s)], [CUICLoggedTime(s)], [Productive(s)], 
    [Night_Productive(s)], [Day_Productive(s)], [Downtime(s)], [Night_Downtime(s)], [Day_Downtime(s)], [Delivery(s)], [Night_Delivery(s)], [Day_Delivery(s)], [Total_IB(s)], [Overall_AHT_Time], [Overall_AHT_Count], [AHT_Phone_time(s)], 
    [AHT_Phone_Count], [AHT_NonPhone_time(s)], [AHT_NonPhone_Count], [Talk_Time(s)], [Talk_Count], [Wrap_Time(s)], [Wrap_Count], [Hold_Time(s)], [Hold_Count], [Phone_CSAT_TP], [Phone_Survey_TP], [NonPhone_CSAT_TP], [NonPhone_Survey_TP], 
    [Phone_CSAT_RS], [Phone_Survey_RS], [NonPhone_CSAT_RS], [NonPhone_Survey_RS], [Phone_CSAT], [Phone_Survey], [NonPhone_CSAT], [NonPhone_Survey], [Csat Score], [Csat Survey], [Csat Score(UB)], [Csat Survey(UB)], [Csat Score(EN)], 
    [Csat Survey(EN)], [Csat Score(XU)], [Csat Survey(XU)], [Csat Score(VI-CSG)], [Csat Survey(VI-CSG)], [Csat Score(VI-CSG Overall)], [Csat Survey(VI-CSG Overall)], [Psat_survey], [Psat_Score], [Psat_survey(VN)], [Psat_Score(VN)], 
    [Psat_survey(Ame)], [Psat_Score(Ame)], [Psat_survey(Bri)], [Psat_Score(Bri)], [customer_score], [customer_weight], [business_score], [business_weight], [compliance_score], [compliance_weight], [personalization_score], 
    [personalization_weight], [proactivity_score], [proactivity_weight], [resolution_score], [resolution_weight], [Total Ploted(s)], [Plotted Productive(s)], [Plotted Downtime(s)], [Plotted Phone(s)], [Plotted Picklist(s)], 
    [Break_Offline Ploted(s)], [Lunch Ploted(s)], [Coaching Ploted(s)], [Team_Meeting Ploted(s)], [Break Ploted(s)], [Training Ploted(s)], [Training_Offline Ploted(s)], [Termination Ploted(s)], [Attendance(s)], [ScheduleSeconds(s)], 
    [StaffTime(s)], [Night_StaffTime(s)], [Day_StaffTime(s)], [Break(s)], [Night_Break(s)], [Day_Break(s)], [Global_Support(s)], [Night_Global_Support(s)], [Day_Global_Support(s)], [Loaner(s)], [Night_Loaner(s)], [Day_Loaner(s)], 
    [Lunch(s)], [Night_Lunch(s)], [Day_Lunch(s)], [Mass_Issue(s)], [Night_Mass_Issue(s)], [Day_Mass_Issue(s)], [Meeting(s)], [Night_Meeting(s)], [Day_Meeting(s)], [Moderation(s)], [Night_Moderation(s)], [Day_Moderation(s)], 
    [New_Hire_Training(s)], [Night_New_Hire_Training(s)], [Day_New_Hire_Training(s)], [Not_Working_Yet(s)], [Night_Not_Working_Yet(s)], [Day_Not_Working_Yet(s)], [Payment_Processing(s)], [Night_Payment_Processing(s)], 
    [Day_Payment_Processing(s)], [Personal_Time(s)], [Night_Personal_Time(s)], [Day_Personal_Time(s)], [Picklist_off_Phone(s)], [Night_Picklist_off_Phone(s)], [Day_Picklist_off_Phone(s)], [Project(s)], [Night_Project(s)], [Day_Project(s)], 
    [RONA(s)], [Night_RONA(s)], [Day_RONA(s)], [Ready_Talking(s)], [Night_Ready_Talking(s)], [Day_Ready_Talking(s)], [Special_Task(s)], [Night_Special_Task(s)], [Day_Special_Task(s)], [Technical_Problems(s)], [Night_Technical_Problems(s)], 
    [Day_Technical_Problems(s)], [Training(s)], [Night_Training(s)], [Day_Training(s)], [Unscheduled_Picklist(s)], [Night_Unscheduled_Picklist(s)], [Day_Unscheduled_Picklist(s)], [Work_Council(s)], [Night_Work_Council(s)], 
    [Day_Work_Council(s)], [Overall CPH tar], [Phone CPH tar], [Non Phone CPH tar], [Quality - Customer Impact tar], [Quality - Business Impact tar], [Quality - Compliance Impact tar], [Quality - Overall tar], [AHT Phone tar], 
    [AHT Non-phone tar], [AHT Overall tar], [Hold (phone) tar], [AACW (phone) tar], [Avg Talk Time tar], [Phone CSAT tar], [Non phone CSAT tar], [Overall CSAT tar], [PSAT tar], [PSAT Vietnamese tar], [PSAT English (American) tar], 
    [PSAT English (Great Britain) tar], [CSAT Reso tar], [Quality - personalization tar], [Quality - proactivity tar], [Quality - resolution tar], [ScheduleHours(H)], [IO_Standard(H)], [IO_Standard_ExcluBreak(H)], [SchedLeave(H)], 
    [SchedUPL(H)], [Site], [Csat Score(VI-CSG Phone)], [Csat Survey(VI-CSG Phone)], [Csat Score(VI-CSG NonPhone)], [Csat Survey(VI-CSG NonPhone)], [Psat_survey_VIPhone], [Psat_Score_VIPhone], [Psat_survey_VINonPhone], [Psat_Score_VINonPhone], 
    [Psat_survey(UB)], [Psat_Score(UB)], [Psat Score(EN)], [Psat Survey(EN)], [Psat Score(EN Phone)], [Psat Survey(EN Phone)], [Psat Score(EN NonPhone)], [Psat Survey(EN NonPhone)], [Production_Start_Date], [On_Contact_Time(s)], 
    [Night_On_Contact_Time(s)], [Day_On_Contact_Time(s)], [LC_Count], [LC_Handling(s)], [LC_ACW(s)], [LC_Hold(s)], [LC_Talk(s)], [LC_CSAT], [LC_Survey]
    )
    SELECT  -- Get Data from final CTE (EEAAO_RAW2)
    [YEAR], [MONTH], [Date], [Week_num], [Week_day], [DPE_ID], [DPE_Name], [OM_ID], [OM_Name], [TL_ID], [TL_Name], [Emp ID], [Emp_Name], [Work Type], [Wave], [Booking Login ID], [TED Name], [cnx_email], [Booking Email], [CUIC Name], 
    [PST_Start_Date], [Termination/Transfer], [Tenure], [Tenure days], [LOB], [LOB Group], [Holiday], [Ramco_Code], [Shift], [Original_Shift], [week_shift], [week_off], [Shift_definition], [Shift_type], [ATD_Mismatch], [Gap_Shift], 
    [PO_Count(MTD)], [PO_Dur(MTD)], [OT_Dur(MTD)], [OvertimeSufficient], [OvertimeOverLimit], [PR_Count(MTD)], [OverConsecutive], [Login], [Logout], [Logout_Count], [Late-Soon], [PR<8.75], [LoggedInOnOffDay], [OT_Registered(s)], 
    [OT_Registered_Type], [Approve OT(s)], [OT_Ramco(s)], [PH_Ramco(s)], [NSA_Ramco(s)], [NotLoggedOutAfterShift], [LoggedInBeforeShift], [LowPerf], [ExceptionReq(s)], [#RONA], [AgentAvailTime(s)], [CUICLoggedTime(s)], [Productive(s)], 
    [Night_Productive(s)], [Day_Productive(s)], [Downtime(s)], [Night_Downtime(s)], [Day_Downtime(s)], [Delivery(s)], [Night_Delivery(s)], [Day_Delivery(s)], [Total_IB(s)], [Overall_AHT_Time], [Overall_AHT_Count], [AHT_Phone_time(s)], 
    [AHT_Phone_Count], [AHT_NonPhone_time(s)], [AHT_NonPhone_Count], [Talk_Time(s)], [Talk_Count], [Wrap_Time(s)], [Wrap_Count], [Hold_Time(s)], [Hold_Count], [Phone_CSAT_TP], [Phone_Survey_TP], [NonPhone_CSAT_TP], [NonPhone_Survey_TP], 
    [Phone_CSAT_RS], [Phone_Survey_RS], [NonPhone_CSAT_RS], [NonPhone_Survey_RS], [Phone_CSAT], [Phone_Survey], [NonPhone_CSAT], [NonPhone_Survey], [Csat Score], [Csat Survey], [Csat Score(UB)], [Csat Survey(UB)], [Csat Score(EN)], 
    [Csat Survey(EN)], [Csat Score(XU)], [Csat Survey(XU)], [Csat Score(VI-CSG)], [Csat Survey(VI-CSG)], [Csat Score(VI-CSG Overall)], [Csat Survey(VI-CSG Overall)], [Psat_survey], [Psat_Score], [Psat_survey(VN)], [Psat_Score(VN)], 
    [Psat_survey(Ame)], [Psat_Score(Ame)], [Psat_survey(Bri)], [Psat_Score(Bri)], [customer_score], [customer_weight], [business_score], [business_weight], [compliance_score], [compliance_weight], [personalization_score], 
    [personalization_weight], [proactivity_score], [proactivity_weight], [resolution_score], [resolution_weight], [Total Ploted(s)], [Plotted Productive(s)], [Plotted Downtime(s)], [Plotted Phone(s)], [Plotted Picklist(s)], 
    [Break_Offline Ploted(s)], [Lunch Ploted(s)], [Coaching Ploted(s)], [Team_Meeting Ploted(s)], [Break Ploted(s)], [Training Ploted(s)], [Training_Offline Ploted(s)], [Termination Ploted(s)], [Attendance(s)], [ScheduleSeconds(s)], 
    [StaffTime(s)], [Night_StaffTime(s)], [Day_StaffTime(s)], [Break(s)], [Night_Break(s)], [Day_Break(s)], [Global_Support(s)], [Night_Global_Support(s)], [Day_Global_Support(s)], [Loaner(s)], [Night_Loaner(s)], [Day_Loaner(s)], 
    [Lunch(s)], [Night_Lunch(s)], [Day_Lunch(s)], [Mass_Issue(s)], [Night_Mass_Issue(s)], [Day_Mass_Issue(s)], [Meeting(s)], [Night_Meeting(s)], [Day_Meeting(s)], [Moderation(s)], [Night_Moderation(s)], [Day_Moderation(s)], 
    [New_Hire_Training(s)], [Night_New_Hire_Training(s)], [Day_New_Hire_Training(s)], [Not_Working_Yet(s)], [Night_Not_Working_Yet(s)], [Day_Not_Working_Yet(s)], [Payment_Processing(s)], [Night_Payment_Processing(s)], 
    [Day_Payment_Processing(s)], [Personal_Time(s)], [Night_Personal_Time(s)], [Day_Personal_Time(s)], [Picklist_off_Phone(s)], [Night_Picklist_off_Phone(s)], [Day_Picklist_off_Phone(s)], [Project(s)], [Night_Project(s)], [Day_Project(s)], 
    [RONA(s)], [Night_RONA(s)], [Day_RONA(s)], [Ready_Talking(s)], [Night_Ready_Talking(s)], [Day_Ready_Talking(s)], [Special_Task(s)], [Night_Special_Task(s)], [Day_Special_Task(s)], [Technical_Problems(s)], [Night_Technical_Problems(s)], 
    [Day_Technical_Problems(s)], [Training(s)], [Night_Training(s)], [Day_Training(s)], [Unscheduled_Picklist(s)], [Night_Unscheduled_Picklist(s)], [Day_Unscheduled_Picklist(s)], [Work_Council(s)], [Night_Work_Council(s)], 
    [Day_Work_Council(s)], [Overall CPH tar], [Phone CPH tar], [Non Phone CPH tar], [Quality - Customer Impact tar], [Quality - Business Impact tar], [Quality - Compliance Impact tar], [Quality - Overall tar], [AHT Phone tar], 
    [AHT Non-phone tar], [AHT Overall tar], [Hold (phone) tar], [AACW (phone) tar], [Avg Talk Time tar], [Phone CSAT tar], [Non phone CSAT tar], [Overall CSAT tar], [PSAT tar], [PSAT Vietnamese tar], [PSAT English (American) tar], 
    [PSAT English (Great Britain) tar], [CSAT Reso tar], [Quality - personalization tar], [Quality - proactivity tar], [Quality - resolution tar], [ScheduleHours(H)], [IO_Standard(H)], [IO_Standard_ExcluBreak(H)], [SchedLeave(H)], 
    [SchedUPL(H)], [Site], [Csat Score(VI-CSG Phone)], [Csat Survey(VI-CSG Phone)], [Csat Score(VI-CSG NonPhone)], [Csat Survey(VI-CSG NonPhone)], [Psat_survey_VIPhone], [Psat_Score_VIPhone], [Psat_survey_VINonPhone], [Psat_Score_VINonPhone], 
    [Psat_survey(UB)], [Psat_Score(UB)], [Psat Score(EN)], [Psat Survey(EN)], [Psat Score(EN Phone)], [Psat Survey(EN Phone)], [Psat Score(EN NonPhone)], [Psat Survey(EN NonPhone)], [Production_Start_Date], [On_Contact_Time(s)], 
    [Night_On_Contact_Time(s)], [Day_On_Contact_Time(s)], [LC_Count], [LC_Handling(s)], [LC_ACW(s)], [LC_Hold(s)], [LC_Talk(s)], [LC_CSAT], [LC_Survey]
    FROM EEAAO_RAW2; 
    RAISERROR('Data insertion into BCOM.EEAAO completed.', 0, 1) WITH NOWAIT;
    PRINT 'Fetching top 5 rows from BCOM.EEAAO as sample data...';
	--Overview Sample Data
	SELECT TOP 5 * FROM BCOM.EEAAO ORDER BY [Emp ID], [Date] DESC;
    PRINT 'Procedure BCOM.Refresh_EEAAO_Data completed successfully.';
    SET NOCOUNT OFF;
END;
GO

-- EXEC BCOM.Refresh_EEAAO_Data;
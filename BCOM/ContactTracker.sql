WITH
TRACKER_RAW AS ( --IMPORT CONTACT TRACKER
SELECT
[Filename], [Id], [Start time], [Completion time],
CAST([Completion time] AS Date) AS [Date],
CAST([Completion time] AS Time) AS [Time],
[Email] AS [cnx_email],
[Name], [Reservation Number], [Contact Types], [Contact Parties], [Unbabel Tool Used?],
[Backlog Case], [How many days since guest contacted? (ex: 30)], [Topics], [Resolutions],
[Reason If Skipped], [CRM used], [Outbound to Senior], [Outbound Status], [Reason (Name - Site of Senior)],
[Note], [Reason for cannot make OB call to Guest], [Is it possible to make Outbound call to Guest? ], [Language], [Approved by (TL/SENIOR)],
[Request Information], [Report Unknown Charge], [Resolve Booking Disruption],[Manage Booking], [Refund Traveller - PbB], [Report Service Issue], 
[Report Incorrect No Show], [Claim We Price Match], [Force Majeure], [Special Request], [Subtopics], [Call out to Guest or Partner], 
[Reason for cannot make OB call to Partner], [Call Time (HH:MM)], [Guest Country], [Partner Country], [Complete call?], [Extra Messages sent to Guest or Partner]
FROM BCOM.ConTrack),
ROSTER_RAW AS ( --IMPORT BCOM.ROSTER
SELECT 
[Shift], [Shift_type], [Original_Shift], [LOB], [week_shift], [week_off], [TL_ID], [TL_Name], [OM_ID], [OM_Name], [DPE_ID], [DPE_Name], [Site], 
[Emp ID], [Emp_Name], [Wave], [Booking Login ID], [TED Name], [cnx_email], [Booking Email], [CUIC Name], [PST_Start_Date], [Production_Start_Date], [Date], [Tenure], 
[Tenure days], [Week_num], [Shift_definition], [YEAR], [MONTH], [Week_day], [Termination/Transfer], [LOB Group], [ScheduleSeconds(s)], [Work Type] 
FROM BCOM.Schedule WHERE [Date] >= '2026-01-01'
)
--------------------------------------------------RUNNING
Select
TRACKER_RAW.[Filename], TRACKER_RAW.[Id] AS [Form ID], ROSTER_RAW.[YEAR], ROSTER_RAW.[MONTH], ROSTER_RAW.[Week_day], TRACKER_RAW.[Date], ROSTER_RAW.[Week_num], 
ROSTER_RAW.[Emp ID], ROSTER_RAW.[Emp_Name], ROSTER_RAW.[LOB], ROSTER_RAW.[Shift], ROSTER_RAW.[Wave], ROSTER_RAW.[Booking Login ID], ROSTER_RAW.[TED Name], 
ROSTER_RAW.[Booking Email], ROSTER_RAW.[CUIC Name], TRACKER_RAW.[Start time], TRACKER_RAW.[Completion time], TRACKER_RAW.[Time], TRACKER_RAW.[cnx_email], 
ROSTER_RAW.[PST_Start_Date], ROSTER_RAW.[Tenure], ROSTER_RAW.[Tenure days], ROSTER_RAW.[Original_Shift], ROSTER_RAW.[LOB Group], ROSTER_RAW.[week_shift], ROSTER_RAW.[week_off], 
ROSTER_RAW.[TL_ID], ROSTER_RAW.[TL_Name], ROSTER_RAW.[OM_ID], ROSTER_RAW.[OM_Name], ROSTER_RAW.[DPE_ID], ROSTER_RAW.[DPE_Name],
TRACKER_RAW.[Reservation Number], TRACKER_RAW.[Contact Types], TRACKER_RAW.[Contact Parties],
TRACKER_RAW.[Unbabel Tool Used?], TRACKER_RAW.[Backlog Case], TRACKER_RAW.[How many days since guest contacted? (ex: 30)], TRACKER_RAW.[Topics], TRACKER_RAW.[Resolutions], 
TRACKER_RAW.[Reason If Skipped], TRACKER_RAW.[CRM used], TRACKER_RAW.[Outbound to Senior], TRACKER_RAW.[Outbound Status], TRACKER_RAW.[Reason (Name - Site of Senior)], 
TRACKER_RAW.[Note], TRACKER_RAW.[Reason for cannot make OB call to Guest], TRACKER_RAW.[Is it possible to make Outbound call to Guest? ], ROSTER_RAW.[Shift_type], TRACKER_RAW.[Language], TRACKER_RAW.[Approved by (TL/SENIOR)],
TRACKER_RAW.[Request Information], TRACKER_RAW.[Report Unknown Charge], TRACKER_RAW.[Resolve Booking Disruption], TRACKER_RAW.[Manage Booking], TRACKER_RAW.[Refund Traveller - PbB], TRACKER_RAW.[Report Service Issue], 
TRACKER_RAW.[Report Incorrect No Show], TRACKER_RAW.[Claim We Price Match], TRACKER_RAW.[Force Majeure], TRACKER_RAW.[Special Request], TRACKER_RAW.[Subtopics], TRACKER_RAW.[Call out to Guest or Partner], 
TRACKER_RAW.[Reason for cannot make OB call to Partner], TRACKER_RAW.[Call Time (HH:MM)], TRACKER_RAW.[Guest Country], TRACKER_RAW.[Partner Country], TRACKER_RAW.[Complete call?], TRACKER_RAW.[Extra Messages sent to Guest or Partner]
FROM TRACKER_RAW
LEFT JOIN ROSTER_RAW ON TRACKER_RAW.[Date] = ROSTER_RAW.[Date] AND TRACKER_RAW.[cnx_email] = ROSTER_RAW.[cnx_email]
WHERE TRACKER_RAW.[Date] >= '2026-10-01'
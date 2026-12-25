-- =====================================================
-- PROJECT: AMAZON PRIME CART ABANDONMENT
-- CUSTOMER SEGMENTATION AND REVENUE ANALYSIS
-- =====================================================

-- PROJECT OBJECTIVE:
-- Analyse customer shopping behaviour, cart abandonment,
-- purchase funnel, customer segments and revenue at risk.

-- TOOLS USED:
-- Excel 2016
-- MySQL Workbench

-- DATA SOURCE:
-- Cleaned Amazon-style simulated shopping session dataset.
-- Data cleaned and prepared in Excel before SQL import.

-- DATABASE SETUP

USE amazon_cart_abandonment;

-- 1. CHECK TOTAL NUMBER OF RECORDS

SELECT COUNT(*) AS Total_Records
FROM cart_sessions;

-- 2. CHECK UNIQUE SESSION IDs

SELECT COUNT(DISTINCT Session_ID) AS Unique_Session_IDs
FROM cart_sessions;

-- 3. CHECK DUPLICATE SESSION IDs

SELECT
    Session_ID,
    COUNT(*) AS Duplicate_Count
FROM cart_sessions
GROUP BY Session_ID
HAVING COUNT(*) > 1;

-- 4. CHECK MISSING SESSION IDs

SELECT COUNT(*) AS Missing_Session_IDs
FROM cart_sessions
WHERE Session_ID IS NULL
   OR TRIM(Session_ID) = '';
   
   -- 5. CHECK MISSING VALUES IN IMPORTANT COLUMNS

SELECT
SUM(Session_ID IS NULL OR TRIM(Session_ID) = '') AS Missing_Session_ID,
SUM(User_ID IS NULL OR TRIM(User_ID) = '') AS Missing_User_ID,
SUM(Session_Date IS NULL OR TRIM(Session_Date) = '') AS Missing_Session_Date,
SUM(Prime_Member_Status IS NULL OR TRIM(Prime_Member_Status) = '') AS Missing_Prime_Status,
SUM(Device_Type IS NULL OR TRIM(Device_Type) = '') AS Missing_Device_Type,
SUM(Traffic_Source IS NULL OR TRIM(Traffic_Source) = '') AS Missing_Traffic_Source,
SUM(Session_Duration_Mins IS NULL OR TRIM(Session_Duration_Mins) = '') AS Missing_Duration,
SUM(Total_Cart_Value IS NULL) AS Missing_Cart_Value,
SUM(Drop_off_Stage IS NULL OR TRIM(Drop_off_Stage) = '') AS Missing_Drop_off_Stage
FROM cart_sessions;

-- 6. VALIDATE MISSING VALUE FLAGS

SELECT
    Value_Missing,
    COUNT(*) AS Total_Records
FROM cart_sessions
GROUP BY Value_Missing
ORDER BY Value_Missing;

-- 7. VALIDATE MISSING CART VALUE RECORDS

SELECT
    COUNT(*) AS Total_Missing_Values,
    SUM(Value_Missing = 1) AS Flagged_Missing_Values,
    SUM(Value_Missing = 0) AS Unflagged_Missing_Values
FROM cart_sessions
WHERE Total_Cart_Value IS NULL;

-- 8. VALIDATE SESSION DURATION FLAGS

SELECT
    Duration_Flag,
    COUNT(*) AS Total_Records
FROM cart_sessions
GROUP BY Duration_Flag
ORDER BY Duration_Flag;

-- 9. INVESTIGATE MISSING SESSION DURATION RECORDS

SELECT
    Session_ID,
    Session_Duration_Mins,
    Duration_Flag
FROM cart_sessions
WHERE Session_Duration_Mins IS NULL
   OR TRIM(Session_Duration_Mins) = '';
   
   
   -- 10. VALIDATE DURATION FLAG CONSISTENCY

SELECT
COUNT(*) AS Flag_Mismatch_Records
FROM cart_sessions
WHERE((Session_Duration_Mins IS NULL
OR TRIM(Session_Duration_Mins) = '')
AND Duration_Flag IS NOT NULL
AND TRIM(Duration_Flag) <> '')
OR(Session_Duration_Mins IS NOT NULL
AND TRIM(Session_Duration_Mins) <> ''AND (Duration_Flag IS NULL
OR TRIM(Duration_Flag) = ''));

-- 11. VALIDATE VALUE FLAG DISTRIBUTION

SELECT
Value_Flag,COUNT(*) AS Total_Records
FROM cart_sessions
GROUP BY Value_Flag
ORDER BY Value_Flag;

-- 12. INVESTIGATE CART VALUE OUTLIERS

SELECT Session_ID,Total_Cart_Value,Value_Flag
FROM cart_sessions
WHERE Value_Flag = 'Outlier'
ORDER BY Total_Cart_Value DESC;

-- 13. VALIDATE OUTLIER CLASSIFICATION

SELECT
SUM(Total_Cart_Value < 0) AS Negative_Value_Records,
SUM(Total_Cart_Value > 1000) AS High_Value_Records,
SUM(Items_in_Cart > 20) AS High_Item_Count_Records,
SUM(Value_Flag = 'Outlier') AS Total_Outlier_Records
FROM cart_sessions;



-- =====================================================
-- PHASE 2: SQL DATA ANALYSIS
-- =====================================================

-- 14. OVERALL BUSINESS PERFORMANCE

-- Calculate total sessions, cart sessions,
-- abandoned sessions and successful purchases

SELECT
COUNT(*) AS Total_Sessions,
SUM(Is_Cart_Session = 1) AS Total_Cart_Sessions,
SUM(CASE WHEN Is_Cart_Session = 1 AND Is_abandoned = 1
THEN 1 ELSE 0 
END) AS Total_Abandoned_Sessions,
SUM(CASE WHEN Drop_off_Stage = 'Success'
THEN 1 ELSE 0
END) AS Successful_Purchases
FROM cart_sessions;

-- 15. CART ABANDONMENT AND CONVERSION RATE

-- Calculate the percentage of cart sessions
-- abandoned and successfully converted

SELECT
ROUND(SUM(Is_abandoned = 1) * 100.0 / SUM(Is_Cart_Session = 1), 2) AS Cart_Abandonment_Rate,
ROUND(SUM(Drop_off_Stage = 'Success') * 100.0 / SUM(Is_Cart_Session = 1), 2) AS Cart_Conversion_Rate
FROM cart_sessions;

-- 16. FUNNEL STAGE ANALYSIS
-- Count sessions at each stage of the shopping funnel

SELECT
Drop_off_Stage,
COUNT(*) AS Total_Sessions
FROM cart_sessions
GROUP BY Drop_off_Stage
ORDER BY CASE Drop_off_Stage
WHEN 'Homepage' THEN 1
WHEN 'Product Page' THEN 2
WHEN 'Cart' THEN 3
WHEN 'Checkout' THEN 4
WHEN 'Payment' THEN 5
WHEN 'Success' THEN 6
ELSE 7 END;

-- 17. PRIME VS NON-PRIME ABANDONMENT ANALYSIS

SELECT
Prime_Member_Status,
SUM(Is_Cart_Session = 1) AS Total_Cart_Sessions,
SUM(Is_Cart_Session = 1 AND Is_abandoned = 1) AS Abandoned_Sessions,
ROUND(SUM(Is_Cart_Session = 1 AND Is_abandoned = 1) * 100.0 / SUM(Is_Cart_Session = 1),2) AS Abandonment_Rate
FROM cart_sessions
GROUP BY Prime_Member_Status
ORDER BY Prime_Member_Status;

-- 18. DEVICE-WISE ABANDONMENT ANALYSIS

SELECT
Device_Type,
SUM(Is_Cart_Session = 1) AS Total_Cart_Sessions,
SUM(Is_Cart_Session = 1 AND Is_abandoned = 1)
AS Abandoned_Sessions,
ROUND(SUM(Is_Cart_Session = 1 AND Is_abandoned = 1) * 100.0 / SUM(Is_Cart_Session = 1),2) AS Abandonment_Rate
FROM cart_sessions
GROUP BY Device_Type
ORDER BY Abandonment_Rate DESC;

-- 19. TRAFFIC SOURCE-WISE ABANDONMENT ANALYSIS

SELECT Traffic_Source,
SUM(Is_Cart_Session = 1) AS Total_Cart_Sessions,
SUM(Is_Cart_Session = 1 AND Is_abandoned = 1) AS Abandoned_Sessions,
ROUND(SUM(Is_Cart_Session = 1 AND Is_abandoned = 1) * 100.0 / SUM(Is_Cart_Session = 1),2) AS Abandonment_Rate
FROM cart_sessions
GROUP BY Traffic_Source
ORDER BY Abandonment_Rate DESC;

-- 20. REVENUE AT RISK BY CUSTOMER SEGMENT

SELECT Segment,COUNT(*) AS Abandoned_Sessions,
ROUND(SUM(Total_Cart_Value), 2) AS Revenue_At_Risk
FROM cart_sessions
WHERE Is_Cart_Session = 1
AND Is_abandoned = 1
AND Value_Flag = 'OK'
AND Total_Cart_Value IS NOT NULL
GROUP BY Segment
ORDER BY Revenue_At_Risk DESC;

-- 21. AVERAGE ABANDONED CART VALUE

SELECT COUNT(*) AS Valid_Abandoned_Carts,
ROUND(AVG(Total_Cart_Value), 2) AS Average_Abandoned_Cart_Value,
ROUND(SUM(Total_Cart_Value), 2) AS Total_Revenue_At_Risk
FROM cart_sessions
WHERE Is_Cart_Session = 1
AND Is_abandoned = 1
AND Value_Flag = 'OK'
AND Total_Cart_Value IS NOT NULL;

-- 22. REVENUE AT RISK BY TRAFFIC SOURCE

SELECT Traffic_Source,COUNT(*) AS Abandoned_Sessions,
ROUND(SUM(Total_Cart_Value), 2) AS Revenue_At_Risk
FROM cart_sessions
WHERE Is_Cart_Session = 1
AND Is_abandoned = 1
AND Value_Flag = 'OK'
AND Total_Cart_Value IS NOT NULL
GROUP BY Traffic_Source
ORDER BY Revenue_At_Risk DESC;


-- 23. CHECKOUT AND PAYMENT ABANDONMENT ANALYSIS

SELECT
SUM(Drop_off_Stage IN ('Checkout', 'Payment')) AS Checkout_Payment_Abandonments,
SUM(Drop_off_Stage IN ('Checkout', 'Payment', 'Success')) AS Sessions_Reaching_Checkout,
ROUND(SUM(Drop_off_Stage IN ('Checkout', 'Payment')) * 100.0 / 
SUM(Drop_off_Stage IN ('Checkout', 'Payment', 'Success')), 2) AS Checkout_Payment_Abandonment_Rate
FROM cart_sessions;

-- 24. SESSION DURATION ANALYSIS

SELECT CASE
WHEN Is_abandoned = 0 THEN 'Successful'
ELSE 'Abandoned'
END AS Session_Status,
ROUND(AVG(Session_Duration_Mins), 2)
AS Average_Session_Duration FROM cart_sessions
WHERE Is_Cart_Session = 1
AND Is_abandoned IN (0, 1)
AND Session_Duration_Mins IS NOT NULL
AND TRIM(Session_Duration_Mins) <> ''
AND Duration_Flag = 'OK'
GROUP BY Session_Status
ORDER BY Session_Status;

-- 25. SESSION DURATION VALIDATION

SELECT
Is_abandoned,COUNT(*) AS Total_Cart_Sessions,
SUM(Session_Duration_Mins IS NULL OR TRIM(Session_Duration_Mins) = '') AS Missing_Duration,
SUM(Session_Duration_Mins IS NOT NULL
AND TRIM(Session_Duration_Mins) <> '') AS Available_Duration,
ROUND(AVG(CASE WHEN Session_Duration_Mins IS NOT NULL
AND TRIM(Session_Duration_Mins) <> ''
AND Duration_Flag = 'OK'
THEN Session_Duration_Mins
END), 2) AS Average_Duration
FROM cart_sessions
WHERE Is_Cart_Session = 1
GROUP BY Is_abandoned
ORDER BY Is_abandoned;


-- 26. CUSTOMER SEGMENT DISTRIBUTION

SELECT
Segment,COUNT(*) AS Total_Sessions,
ROUND(AVG(Total_Cart_Value), 2) AS Average_Cart_Value
FROM cart_sessions
GROUP BY Segment
ORDER BY Total_Sessions DESC;


-- 27. FINAL DATA QUALITY SUMMARY

SELECT
COUNT(*) AS Total_Records,
COUNT(DISTINCT Session_ID) AS Unique_Sessions,
SUM(Is_Cart_Session = 1) AS Cart_Sessions,
SUM(Is_abandoned = 1) AS Abandoned_Sessions,
SUM(Value_Missing = 1) AS Missing_Value_Records,
SUM(Value_Flag = 'Outlier') AS Value_Outlier_Records,
SUM(Session_Duration_Mins IS NULL OR TRIM(Session_Duration_Mins) = '') AS Missing_Duration_Records
FROM cart_sessions;


-- HIGH-VALUE ABANDONERS: VALID AVERAGE CART VALUE

SELECT
COUNT(*) AS Valid_Sessions,
ROUND(AVG(Total_Cart_Value), 2) AS Average_Cart_Value
FROM cart_sessions
WHERE Segment = 'High-Value Abandoners'
AND Value_Flag = 'OK'
AND Total_Cart_Value IS NOT NULL;

-- LOW-VALUE ABANDONERS: VALID AVERAGE CART VALUE

SELECT
COUNT(*) AS Valid_Sessions,
ROUND(AVG(Total_Cart_Value), 2) AS Average_Cart_Value
FROM cart_sessions
WHERE Segment = 'Low-Value Abandoners'
AND Value_Flag = 'OK'
AND Total_Cart_Value IS NOT NULL;

-- MID-VALUE ABANDONERS: VALID AVERAGE CART VALUE

SELECT
COUNT(*) AS Valid_Sessions,
ROUND(AVG(Total_Cart_Value), 2) AS Average_Cart_Value
FROM cart_sessions
WHERE Segment = 'Mid-Value Abandoners'
AND Value_Flag = 'OK'
AND Total_Cart_Value IS NOT NULL;



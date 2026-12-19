BULK INSERT jomato_raw
FROM "C:\Users\jayra\Desktop\jomato\Jomato.csv"
WITH (
    FORMAT          = 'CSV',
    FIELDQUOTE      = '"',
    FIRSTROW        = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR   = '\n',
    CODEPAGE        = '65001');
GO

SELECT COUNT(*) AS rows_loaded FROM jomato_raw;

select * from jomato_raw
---------- DATA CLEANING
 
SELECT
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Rating)), '')       IS NULL THEN 1 ELSE 0 END) AS missing_rating,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(AverageCost)), '')  IS NULL THEN 1 ELSE 0 END) AS missing_avg_cost,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(CuisinesType)), '') IS NULL THEN 1 ELSE 0 END) AS missing_cuisine,
    SUM(CASE WHEN NULLIF(LTRIM(RTRIM(Area)), '')         IS NULL THEN 1 ELSE 0 END) AS missing_area
FROM jomato_raw;

-- duplicate OrderId (should return 0 rows)
SELECT OrderId, COUNT(*) AS times
FROM jomato_raw
GROUP BY OrderId
HAVING COUNT(*) > 1;

-- same restaurant name repeated? These are different branches, so we keep them
SELECT RestaurantName, COUNT(*) AS branches
FROM jomato_raw
GROUP BY RestaurantName
HAVING COUNT(*) > 1;

-- extra spaces in text columns
SELECT COUNT(*) AS rows_with_extra_spaces
FROM jomato_raw
WHERE RestaurantName <> LTRIM(RTRIM(RestaurantName))
   OR CuisinesType   <> LTRIM(RTRIM(CuisinesType))
   OR Area           <> LTRIM(RTRIM(Area));
GO


----- Build the clean table -------------------------------------------
DROP TABLE IF EXISTS jomato;
GO

CREATE TABLE jomato (
    order_id         INT PRIMARY KEY,
    restaurant_name  NVARCHAR(200),
    restaurant_type  NVARCHAR(100),
    rating           DECIMAL(2,1),      -- stays NULL if missing (not forced to 0)
    no_of_rating     INT,
    average_cost     INT,               -- stays NULL if missing
    online_order     TINYINT,           -- 1 = Yes, 0 = No
    table_booking    TINYINT,           -- 1 = Yes, 0 = No
    cuisines_type    NVARCHAR(200),
    area             NVARCHAR(100),
    local_address    NVARCHAR(100),
    delivery_time    INT);
GO

 
INSERT INTO jomato
SELECT
    TRY_CAST(LTRIM(RTRIM(OrderId)) AS INT),
    LTRIM(RTRIM(RestaurantName)),
    LTRIM(RTRIM(RestaurantType)),
    TRY_CAST(NULLIF(LTRIM(RTRIM(Rating)), '')      AS DECIMAL(2,1)),   
    TRY_CAST(NULLIF(LTRIM(RTRIM(NoOfRating)), '')  AS INT),
    TRY_CAST(NULLIF(LTRIM(RTRIM(AverageCost)), '') AS INT),
    CASE WHEN LOWER(LTRIM(RTRIM(OnlineOrder)))  = 'yes' THEN 1 ELSE 0 END,
    CASE WHEN LOWER(LTRIM(RTRIM(TableBooking))) = 'yes' THEN 1 ELSE 0 END,
    LTRIM(RTRIM(CuisinesType)),
    LTRIM(RTRIM(Area)),
    LTRIM(RTRIM(LocalAddress)),
    TRY_CAST(NULLIF(LTRIM(RTRIM(REPLACE(DeliveryTime, CHAR(13), ''))), '') AS INT)
FROM jomato_raw;
GO


 
SELECT COUNT(*)                                        AS total_rows,
       SUM(CASE WHEN rating IS NULL THEN 1 ELSE 0 END)       AS null_rating,
       SUM(CASE WHEN average_cost IS NULL THEN 1 ELSE 0 END) AS null_avg_cost,
       SUM(CASE WHEN table_booking = 1 THEN 1 ELSE 0 END)    AS table_booking_yes,
       MIN(rating) AS min_rating, MAX(rating) AS max_rating,
       MIN(delivery_time) AS min_delivery, MAX(delivery_time) AS max_delivery
FROM jomato;
GO

 


/* =====================================================================
   QUESTION 1
   Create a stored procedure to display the restaurant name, type and
   cuisine where the table booking is not zero.

   
   ===================================================================== */

CREATE OR ALTER PROCEDURE sp_table_booking_restaurants
AS
BEGIN
    SELECT restaurant_name,
           restaurant_type,
           cuisines_type
    FROM jomato
    WHERE table_booking <> 0;
END;
GO

-- run the procedure
EXEC sp_table_booking_restaurants;
GO

-- sanity check: count should be 744
SELECT COUNT(*) AS restaurants_with_table_booking
FROM jomato
WHERE table_booking <> 0;
GO


/* =====================================================================
   QUESTION 2
   Create a transaction and update the cuisine type 'Cafe' to 'Cafeteria'.
   Check the result and rollback it.

  
   ===================================================================== */

-- before the update
SELECT COUNT(*) AS cafe_before FROM jomato WHERE cuisines_type = 'Cafe';

BEGIN TRANSACTION;

UPDATE jomato
SET cuisines_type = 'Cafeteria'
WHERE cuisines_type = 'Cafe';

-- check the result inside the transaction
SELECT COUNT(*) AS cafeteria_after_update
FROM jomato
WHERE cuisines_type = 'Cafeteria';

SELECT COUNT(*) AS cafe_left_after_update
FROM jomato
WHERE cuisines_type = 'Cafe';

-- undo the change
ROLLBACK TRANSACTION;

-- check again: Cafe rows should be back, Cafeteria should be 0
SELECT COUNT(*) AS cafe_after_rollback      FROM jomato WHERE cuisines_type = 'Cafe';
SELECT COUNT(*) AS cafeteria_after_rollback FROM jomato WHERE cuisines_type = 'Cafeteria';
GO


/* =====================================================================
   QUESTION 3
   Generate a row number column and find the top 5 areas with the highest
   rating of restaurants.

 
   ===================================================================== */
WITH area_rating AS (
    SELECT area,
           COUNT(*)                          AS restaurants,
           CAST(AVG(rating) AS DECIMAL(3,2)) AS avg_rating
    FROM jomato
    WHERE rating IS NOT NULL
    GROUP BY area
),
ranked AS (
    SELECT ROW_NUMBER() OVER (ORDER BY avg_rating DESC) AS row_num,
           area,
           restaurants,
           avg_rating
    FROM area_rating
)
SELECT row_num, area, restaurants, avg_rating
FROM ranked
WHERE row_num <= 5
ORDER BY row_num;
GO

/* Analyst note: ratings with very few restaurants can be misleading, so
   the number of restaurants in each area is shown next to the average. */


/* =====================================================================
   QUESTION 4
   Use the while loop to display 1 to 50.

    
   ===================================================================== */
DECLARE @i INT = 1;
DECLARE @numbers TABLE (num INT);

WHILE @i <= 50
BEGIN
    INSERT INTO @numbers VALUES (@i);
    SET @i = @i + 1;
END;

SELECT num FROM @numbers;
GO


/* =====================================================================
   QUESTION 5
   Write a query to create a Top rating view to store the generated top 5
   highest rating of restaurants.

   
   ===================================================================== */
CREATE OR ALTER VIEW top_rating AS
SELECT TOP 5
       ROW_NUMBER() OVER (ORDER BY AVG(rating) DESC) AS row_num,
       area,
       COUNT(*)                          AS restaurants,
       CAST(AVG(rating) AS DECIMAL(3,2)) AS avg_rating
FROM jomato
WHERE rating IS NOT NULL
GROUP BY area
ORDER BY AVG(rating) DESC;
GO

-- use the view
SELECT * FROM top_rating;
GO

 
CREATE OR ALTER VIEW top_rating_restaurants AS
SELECT TOP 5
       restaurant_name, area, rating, no_of_rating
FROM jomato
WHERE rating IS NOT NULL
  AND no_of_rating >= 100
ORDER BY rating DESC, no_of_rating DESC;
GO

SELECT * FROM top_rating_restaurants;
GO


/* =====================================================================
   QUESTION 6
   Create a trigger that gives a message whenever a new record is inserted.

    
   ===================================================================== */
CREATE OR ALTER TRIGGER trg_after_jomato_insert
ON jomato
AFTER INSERT
AS
BEGIN
    PRINT 'Message: a new record has been inserted into the jomato table.';

    -- also show which record was added
    SELECT 'New record inserted' AS message,
           order_id,
           restaurant_name
    FROM inserted;
END;
GO

-- test: insert one dummy restaurant inside a transaction, then undo it
-- run this whole block together
BEGIN TRANSACTION;

INSERT INTO jomato
    (order_id, restaurant_name, restaurant_type, rating, no_of_rating,
     average_cost, online_order, table_booking, cuisines_type, area,
     local_address, delivery_time)
VALUES
    (99999, 'Test Restaurant', 'Cafe', 4.0, 100,
     300, 1, 1, 'Cafe, Beverages', 'Indiranagar',
     'Indiranagar', 30);

ROLLBACK TRANSACTION;      -- remove the test row

-- confirm test row is gone (should return 0 rows)
SELECT * FROM jomato WHERE order_id = 99999;
GO

/* ======================= END OF ASSIGNMENT ======================= */

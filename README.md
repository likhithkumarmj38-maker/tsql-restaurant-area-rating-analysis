# tsql-restaurant-area-rating-analysis
T-SQL project on a 7,104-record Bengaluru restaurant sample: staging and cleaning, NULL handling, area ranking with ROW_NUMBER, views, transactions with rollback, triggers and stored procedures.  

Topics Covered: sql-server ,t-sql,data-cleaning ,exploratory-data-analysis, window-functions ,stored-procedures, triggers data-analytics (essential topic is covered not all)

# T-SQL Restaurant Area Rating Analysis

An exploratory data analysis in Microsoft SQL Server (T-SQL) on a sample of 7,104 Bengaluru restaurant records. The project covers staging and cleaning, NULL handling, ranking with window functions, and core SQL objects (procedures, views, transactions, triggers).

> **Disclaimer:** The dataset is an incomplete sample. Findings describe the analyzed records only and should not be generalized to all Bengaluru restaurants. This is an independent learning project and is not linked to any company.

## Questions Explored

1. Which restaurants offer table booking?
2. Which areas have the highest average rating?
3. How can a data change be tested without damaging the table?
4. How can the top results be reused without rewriting the query?
5. How can the database flag every new record?

## Data

- 7,104 records, 12 columns: OrderId, RestaurantName, RestaurantType, Rating, No.of.Rating, AverageCost, OnlineOrder, TableBooking, CuisinesType, Area, LocalAddress, Delivery time
- The data file is not included in this repository. To run the script, use a CSV with the same columns.

## Data Cleaning

| Issue | Action |
|---|---|
| Messy values can break an import | Loaded into a text staging table (`jomato_raw`), then converted types with `TRY_CAST` |
| Commas inside cuisine values | `BULK INSERT` with `FORMAT = 'CSV'` and `FIELDQUOTE` |
| 68 missing ratings, 57 missing average costs | Kept as NULL (not 0), so `AVG()` ignores them |
| Yes/No columns | Converted to 1/0 (`TINYINT`) |
| Extra spaces | Removed with `LTRIM` / `RTRIM` |
| Hidden carriage return in the last column | Removed with `REPLACE(..., CHAR(13), '')` |
| Duplicates | `OrderId` is unique, so no rows were removed. Repeated restaurant names are treated as separate branches. |

## Key Findings

- 744 of 7,104 records (10.5%) indicate table-booking availability.
- Brigade Road had the highest average rating (3.68) among the 30 areas in this sample, with 464 records.
- The top five areas range from 3.59 to 3.68, so the differences are small.
- `= 'Cafe'` matched 85 rows, while `LIKE '%Cafe%'` matched 519.

## SQL Concepts Covered

| Task | Concept |
|---|---|
| List restaurants with table booking | Stored procedure |
| Update 'Cafe' to 'Cafeteria', check, then undo | Transaction, `ROLLBACK` |
| Top 5 areas by average rating | CTE, `ROW_NUMBER()` |
| Display numbers 1 to 50 | `WHILE` loop, table variable |
| Store the top 5 areas for reuse | View |
| Message on every new insert | `AFTER INSERT` trigger |

## How to Run

1. Open `sql/restaurant_analysis.sql` in SSMS, Azure Data Studio or VS Code (SQL Server extension).
2. Run Step 0 and Step 1 to create the database and staging table.
3. Set the file path in the `BULK INSERT` statement to your CSV and run it. The row count should be 7,104.
4. Run Step 2 (cleaning), then Questions 1 to 6 in order.

**Requirements:** SQL Server 2017 or later.

## What I Learned

- `TRY_CAST()` returns NULL when a conversion fails, which allows safe loading and cleaning.
- Keeping missing values as NULL avoids distorting averages.
- `=` and `LIKE '%...%'` can match very different numbers of rows.
- Transactions with `ROLLBACK` allow safe testing of data changes.
- `ROW_NUMBER()` gives unique numbers, while `RANK()` gives tied values the same rank.
- SQL Server and MySQL syntax differ (for example `TOP` vs `LIMIT`).

## Limitations

- The dataset is an incomplete sample.
- Ratings are used as provided and were not independently verified.
- Areas with fewer records have less reliable averages.

## License

MIT License. See `LICENSE`.

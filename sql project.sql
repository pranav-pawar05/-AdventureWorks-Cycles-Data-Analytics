create database adventureworks;
use adventureworks;

--#0. Union of Fact Internet sales and Fact internet sales new
CREATE TABLE sales_master AS
SELECT * FROM factinternetsales
UNION ALL
SELECT * FROM factinternetsales_new;
-------------------------------------------------------------------------------------
--#1.Productname from the Product sheet to Sales sheet.
SELECT
    s.ï»¿ProductKey,
    p.EnglishProductName
FROM sales_master as s
LEFT JOIN dimproduct as p
    ON s.ï»¿ProductKey = p.ï»¿ProductKey; ### display product key product name just left join
    
ALTER TABLE sales_master
ADD COLUMN ProductName VARCHAR(255);## creating a column

UPDATE sales_master s
JOIN dimproduct p
    ON s.ï»¿ProductKey = p.ï»¿ProductKey
SET s.ProductName = p.EnglishProductName; ## addind column productname to sales_master

------------------------------------------------------------------------------------------------------------    
    
 --#2.Customerfullname from the Customer and Unit Price from Product sheet to Sales sheet.  
 select
	s.*,
	concat(c.firstName," ",c.middleName," ",c.lastname) as CustomerFullName,
    p.unitprice
from sales_master s
left join dimcustomer c
on s.customerkey = c.ï»¿CustomerKey
left join dimproduct p
on s.ï»¿ProductKey = p.ï»¿ProductKey;

ALTER TABLE dimcustomer
ADD COLUMN CustomerFullName VARCHAR(150);

UPDATE dimcustomer
SET CustomerFullName = TRIM(
    CONCAT_WS(' ',
        NULLIF(TRIM(FirstName), ''),
        NULLIF(TRIM(MiddleName), ''),
        NULLIF(TRIM(LastName), '')
    )
);

-----------------------------------------------------------------------------------------

--#3.calcuate the following fields from the Orderdatekey field ( First Create a Date Field from Orderdatekey)

ALTER TABLE sales_master
ADD COLUMN Year INT,
ADD COLUMN MonthNo INT,
ADD COLUMN MonthFullName VARCHAR(20),
ADD COLUMN Quarter VARCHAR(2),
ADD COLUMN YearMonth VARCHAR(10),
ADD COLUMN WeekdayNo INT,
ADD COLUMN WeekdayName VARCHAR(20),
ADD COLUMN FinancialMonth INT,
ADD COLUMN FinancialQuarter VARCHAR(2);

UPDATE sales_master
SET OrderDate = STR_TO_DATE(
    CAST(OrderDateKey AS CHAR),
    '%Y%m%d'
);  #CAST() converts one data type into another  

UPDATE sales_master
SET
    Year = YEAR(OrderDate),

    MonthNo = MONTH(OrderDate),

    MonthFullName = MONTHNAME(OrderDate),

    Quarter = CONCAT('Q', QUARTER(OrderDate)),

    YearMonth = DATE_FORMAT(OrderDate, '%Y-%b'),

    WeekdayNo = WEEKDAY(OrderDate) + 1,

    WeekdayName = DAYNAME(OrderDate),

    FinancialMonth = MOD(MONTH(OrderDate) - 4 + 12, 12) + 1,

    FinancialQuarter = CONCAT(
        'Q',
        CEIL((MOD(MONTH(OrderDate) - 4 + 12, 12) + 1) / 3)
    );
SELECT * FROM sales_master;
---------------------------------------------------------------------------------

--#4.Calculate the Sales amount uning the columns(unit price,order quantity,unit discount)
UPDATE sales_master
SET SalesAmount =
    UnitPrice * OrderQuantity * (1 - UnitPriceDiscountPct);
    
SELECT
    ï»¿ProductKey,
    UnitPrice,
    OrderQuantity,
	UnitPriceDiscountPct,
    SalesAmount
FROM sales_master;
--------------------------------------------------------------------------------------

--#5.Calculate the Productioncost uning the columns(unit cost ,order quantity)
ALTER TABLE sales_master
ADD COLUMN ProductionCost DECIMAL(15,2);

UPDATE sales_master
SET ProductionCost = ProductStandardCost * OrderQuantity;

SELECT
    ï»¿ProductKey,
    UnitPrice,
    OrderQuantity,
	UnitPriceDiscountPct,
    SalesAmount,
    ProductionCost
FROM sales_master;
--------------------------------------------------------------------
--#6.Calculate the profit
ALTER TABLE sales_master
ADD COLUMN Profit DECIMAL(15,2);

UPDATE sales_master
SET Profit = SalesAmount - ProductionCost;

SELECT
    ï»¿ProductKey,
    UnitPrice,
    OrderQuantity,
	UnitPriceDiscountPct,
    SalesAmount,
    ProductionCost,
    Profit
FROM sales_master;
---------------------------------------------------------------------------------

--#7.Create a table for month and sales (provide the Year as filter to select a particular Year)----CHANGE YEAR 
SELECT
    Year,
    MonthNo,
    MonthFullName,
    SUM(SalesAmount) AS TotalSales
FROM sales_master
WHERE Year = 2014
GROUP BY
    Year,
    MonthNo,
    MonthFullName
ORDER BY
    MonthNo;
    
--#ALL YEAR IN TOTAL
SELECT
    MonthNo,
    MonthFullName,
    SUM(CASE WHEN Year = 2011 THEN SalesAmount ELSE 0 END) AS Sales_2011,
    SUM(CASE WHEN Year = 2012 THEN SalesAmount ELSE 0 END) AS Sales_2012,
    SUM(CASE WHEN Year = 2013 THEN SalesAmount ELSE 0 END) AS Sales_2013,
    SUM(CASE WHEN Year = 2014 THEN SalesAmount ELSE 0 END) AS Sales_2014
FROM sales_master
GROUP BY MonthNo, MonthFullName
ORDER BY MonthNo;
----------------------------------------------------------------------------------------------------------    
--#8.Create a table to show yearwise Sales
SELECT
    Year,
    SUM(SalesAmount) AS TotalSales
FROM sales_master
GROUP BY Year
ORDER BY Year;
-------------------------------------------------------------------------------------------------------------

--#9.Create table to show Monthwise sales
SELECT
    MonthNo,
    MonthFullName,
    SUM(SalesAmount) AS TotalSales
FROM sales_master
GROUP BY
    MonthNo,
    MonthFullName
ORDER BY
    MonthNo;
----------------------------------------------------------------------------------------------------------------
    
--#10.Create a table to show Quarterwise sales
SELECT
    Quarter,
    SUM(SalesAmount) AS TotalSales
FROM sales_master
GROUP BY Quarter
ORDER BY Quarter;
------------------------------------------------------------------------------------------------------------------

--#11.Create table to show Salesamount and Productioncost together
SELECT
    Year,
    MonthNo,
    MonthFullName,
    SUM(SalesAmount) AS TotalSales,
    SUM(ProductionCost) AS TotalProductionCost
FROM sales_master
GROUP BY
    Year,
    MonthNo,
    MonthFullName
ORDER BY
    Year,
    MonthNo;
 -------------------------------------------------------------------------------------------------------------
 
--#12.Build addtional KPI /Charts for Performance by Products, Customers, Region
--#12A. Product Performance Analysis
--# Top 10 Products quantity sold,production cost,sales,profit
SELECT
    ï»¿ProductKey,
    ProductName,
    SUM(OrderQuantity) AS TotalQuantitysold,
    SUM(ProductionCost) AS TotalProductionCost,
    SUM(SalesAmount) AS TotalSales,
     SUM(Profit) AS TotalProfit
FROM sales_master
GROUP BY ï»¿ProductKey,ProductName
ORDER BY TotalSales DESC
LIMIT 10;


--#12B. Customer Performance Analysis
--# Top 10 Customers by totalorders,Sales,profit
SELECT
    s.CustomerKey,
    c.CustomerFullName,
	COUNT(DISTINCT s.SalesOrderNumber) AS TotalOrders,
    SUM(s.SalesAmount) AS TotalSales,
    SUM(s.Profit) AS TotalProfit
FROM sales_master s
LEFT JOIN dimcustomer c
    ON s.CustomerKey = c.ï»¿CustomerKey
GROUP BY
    s.CustomerKey,
    c.CustomerFullName
ORDER BY TotalSales DESC
LIMIT 10;

--#12c. Region Performance Analysis
--# Region-wise sales and profit
SELECT
    t.ï»¿SalesTerritoryKey,
    t. SalesTerritoryRegion,
    t.SalesTerritoryCountry,
	COUNT(DISTINCT s.SalesOrderNumber) AS TotalOrders,
    SUM(s.SalesAmount) AS TotalSales,
    SUM(s.Profit) AS TotalProfit
  
FROM sales_master s
LEFT JOIN dimsalesterritory t
    ON s.SalesTerritoryKey = t.ï»¿SalesTerritoryKey
GROUP BY  t.ï»¿SalesTerritoryKey,
		t. SalesTerritoryRegion,
    t.SalesTerritoryCountry
ORDER BY TotalSales DESC;


---#kpi
SELECT
	COUNT(DISTINCT s.SalesOrderNumber) AS TotalDistinctOrders,
	SUM(s.OrderQuantity) AS TotalproductSold,
	SUM(s.ProductionCost) AS TotalProductionCost,
	SUM(s.SalesAmount) AS TotalSalesAmount,
	SUM(s.Profit) AS TotalProfit,
	ROUND(
        (SUM(s.Profit) / NULLIF(SUM(s.SalesAmount), 0)) * 100,
        2
    ) AS ProfitMarginPercentage

FROM sales_master s
ORDER BY TotalSalesAmount DESC;





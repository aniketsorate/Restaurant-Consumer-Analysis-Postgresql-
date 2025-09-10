-- basic_queries_postgresql.sql

-- 1. List all details of consumers who live in the city of 'Cuernavaca'
SELECT * FROM consumers
WHERE "City" = 'Cuernavaca';

-- 2. Find the Consumer_ID, Age, and Occupation of all consumers who are 'Students' AND are 'Smokers'
SELECT "Consumer_ID", "Age", "Occupation" 
FROM consumers
WHERE "Occupation" = 'Student' AND "Smoker" = 'Yes';

-- 3. List the Name, City, Alcohol_Service, and Price of all restaurants 
--    that serve 'Wine & Beer' and have a 'Medium' price level
SELECT "Name", "City", "Alcohol_Service", "Price" 
FROM restaurants
WHERE "Alcohol_Service" = 'Wine & Beer' AND "Price" = 'Medium';

-- 4. Find the names and cities of all restaurants that are part of a 'Franchise'
SELECT "Name", "City" 
FROM restaurants
WHERE "Franchise" = 'Yes';

-- 5. Show the Consumer_ID, Restaurant_ID, and Overall_Rating for all ratings 
--    where the Overall_Rating was 'Highly Satisfactory' (value of 2)
SELECT "Consumer_ID", "Restaurant_ID", "Overall_Rating" 
FROM ratings
WHERE "Overall_Rating" = 2;

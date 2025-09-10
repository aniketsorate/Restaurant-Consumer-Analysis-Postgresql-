-- where_orderby_queries_postgresql.sql

-- 1. List Consumer_IDs and count of restaurants they've rated for students with more than 2 ratings
SELECT c."Consumer_ID", COUNT(rt."Restaurant_ID") AS no_of_restaurant_rated
FROM consumers c
JOIN ratings rt ON rt."Consumer_ID" = c."Consumer_ID"
WHERE c."Occupation" = 'Student'
GROUP BY c."Consumer_ID"
HAVING COUNT(rt."Restaurant_ID") > 2
ORDER BY no_of_restaurant_rated;

-- 2. Categorize consumers by Engagement_Score (age divided by 10)
SELECT "Consumer_ID", "Age", ("Age"/10) AS engagement_score
FROM consumers
WHERE ("Age"/10) = 2 AND "Transportation_Method" = 'Public'
ORDER BY engagement_score;

-- 3. Restaurant average ratings in Cuernavaca greater than 1.0
SELECT r."Name", r."City", AVG(rt."Overall_Rating") AS avgoverallrating
FROM ratings rt
JOIN restaurants r ON r."Restaurant_ID" = rt."Restaurant_ID"
WHERE r."City" = 'Cuernavaca'
GROUP BY r."Name", r."City"
HAVING AVG(rt."Overall_Rating") > 1.0;

-- 4. Married consumers with equal food and service ratings (overall rating = 2)
SELECT DISTINCT c."Consumer_ID", c."Age"
FROM consumers c
JOIN ratings rt ON rt."Consumer_ID" = c."Consumer_ID"
WHERE c."Marital_Status" = 'Married'
  AND rt."Food_Rating" = rt."Service_Rating"
  AND rt."Overall_Rating" = 2;

-- 5. Employed consumers who gave Food_Rating = 0 in Ciudad Victoria
SELECT c."Consumer_ID", c."Age", r."Name"
FROM consumers c
JOIN ratings rt ON rt."Consumer_ID" = c."Consumer_ID"
JOIN restaurants r ON r."Restaurant_ID" = rt."Restaurant_ID"
WHERE c."Occupation" = 'Employed'
  AND rt."Food_Rating" = 0
  AND r."City" = 'Ciudad Victoria';

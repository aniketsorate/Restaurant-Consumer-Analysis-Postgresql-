-- joins_subqueries_postgresql.sql

-- 1. Restaurants with Overall_Rating of 2
SELECT DISTINCT r."Name", r."City" 
FROM restaurants r
INNER JOIN ratings rt ON r."Restaurant_ID" = rt."Restaurant_ID"
WHERE rt."Overall_Rating" = 2;

-- 2. Consumers who rated restaurants in San Luis Potosi
SELECT DISTINCT c."Consumer_ID", c."Age" 
FROM consumers c
JOIN ratings rt ON c."Consumer_ID" = rt."Consumer_ID"
JOIN restaurants re ON re."Restaurant_ID" = rt."Restaurant_ID"
WHERE re."City" = 'San Luis Potosi'
ORDER BY c."Consumer_ID" ASC;

-- 3. Mexican restaurants rated by consumer U1001
SELECT r."Name"
FROM restaurants r
JOIN restaurant_cuisines rc ON r."Restaurant_ID" = rc."Restaurant_ID"
JOIN ratings rt ON r."Restaurant_ID" = rt."Restaurant_ID"
WHERE rc."Cuisine" = 'Mexican' AND rt."Consumer_ID" = 'U1001';

-- 4. Consumers who prefer American cuisine with Medium budget
SELECT c.*
FROM consumers c
JOIN consumer_preferences cp ON cp."Consumer_ID" = c."Consumer_ID"
WHERE cp."Preferred_Cuisine" = 'American' AND c."Budget" = 'Medium';

-- 5. Restaurants with Food_Rating lower than average
SELECT r."Name", r."City"
FROM restaurants r
JOIN ratings rt ON r."Restaurant_ID" = rt."Restaurant_ID"
GROUP BY r."Name", r."City"
HAVING AVG(rt."Food_Rating") < (
    SELECT AVG("Food_Rating") FROM ratings
);

-- 6. Consumers who rated restaurants but not Italian cuisine
SELECT DISTINCT c."Consumer_ID", c."Age", c."Occupation"
FROM consumers c
JOIN ratings rt ON rt."Consumer_ID" = c."Consumer_ID"
WHERE c."Consumer_ID" NOT IN (
    SELECT rt2."Consumer_ID" 
    FROM ratings rt2
    JOIN restaurant_cuisines rc ON rc."Restaurant_ID" = rt2."Restaurant_ID"
    WHERE rc."Cuisine" = 'Italian'
)
ORDER BY c."Consumer_ID";

-- 7. Restaurants rated by consumers older than 30
SELECT DISTINCT r."Name"
FROM restaurants r
WHERE r."Restaurant_ID" IN (
    SELECT rt."Restaurant_ID"
    FROM ratings rt
    JOIN consumers c ON c."Consumer_ID" = rt."Consumer_ID"
    WHERE c."Age" > 30
)
ORDER BY r."Name";

-- 8. Mexican cuisine preferrers who gave Overall_Rating of 0
SELECT DISTINCT c."Consumer_ID", c."Occupation"
FROM consumers c
JOIN consumer_preferences cp ON c."Consumer_ID" = cp."Consumer_ID"
JOIN ratings rt ON rt."Consumer_ID" = c."Consumer_ID"
WHERE cp."Preferred_Cuisine" = 'Mexican'
  AND rt."Overall_Rating" = 0
ORDER BY c."Consumer_ID";

-- 9. Pizzeria restaurants in cities with Student consumers
SELECT DISTINCT r."Name", r."City"
FROM restaurants r
JOIN restaurant_cuisines rc ON r."Restaurant_ID" = rc."Restaurant_ID"
WHERE rc."Cuisine" = 'Pizzeria'
  AND r."City" IN (
      SELECT DISTINCT c."City"
      FROM consumers c
      WHERE c."Occupation" = 'Student'
  )
ORDER BY r."Name";

-- 10. Social Drinkers who rated restaurants with No parking
SELECT DISTINCT c."Consumer_ID", c."Age"
FROM consumers c
JOIN ratings rt ON rt."Consumer_ID" = c."Consumer_ID"
JOIN restaurants r ON r."Restaurant_ID" = rt."Restaurant_ID"
WHERE c."Drink_Level" = 'Social Drinker'
  AND r."Parking" = 'No';

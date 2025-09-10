-- advanced_sql_postgresql.sql

-- 1. CTE: Consumers in San Luis Potosi who rated Mexican restaurants with rating 2
WITH defined_city AS (
    SELECT "Consumer_ID", "Age" FROM consumers
    WHERE "City" = 'San Luis Potosi'
)
SELECT DISTINCT c."Consumer_ID", c."Age", r."Name"
FROM defined_city c
JOIN ratings rt ON c."Consumer_ID" = rt."Consumer_ID"
JOIN restaurants r ON r."Restaurant_ID" = rt."Restaurant_ID"
JOIN restaurant_cuisines rc ON rc."Restaurant_ID" = r."Restaurant_ID"
WHERE rc."Cuisine" = 'Mexican' AND rt."Overall_Rating" = 2;

-- 2. Average age by occupation for consumers who made ratings
SELECT "Occupation", AVG("Age") AS avgage
FROM (
    SELECT c."Occupation", c."Age"
    FROM consumers c
    JOIN ratings rt ON rt."Consumer_ID" = c."Consumer_ID"
) AS atleast_one_rating
GROUP BY "Occupation";

-- 3. CTE: Rank ratings within each restaurant in Cuernavaca
WITH restaurant_ranking AS (
    SELECT r."Restaurant_ID", rt."Consumer_ID", rt."Overall_Rating"
    FROM ratings rt
    JOIN restaurants r ON rt."Restaurant_ID" = r."Restaurant_ID"
    WHERE r."City" = 'Cuernavaca'
)
SELECT "Restaurant_ID", "Consumer_ID", "Overall_Rating",
    RANK() OVER (
        PARTITION BY "Restaurant_ID"
        ORDER BY "Overall_Rating" DESC
    ) AS rating_rank
FROM restaurant_ranking;

-- 4. Window function: Consumer average rating
SELECT "Consumer_ID", "Restaurant_ID", "Overall_Rating",
    AVG("Overall_Rating") OVER (
        PARTITION BY "Consumer_ID"
    ) AS avg_rating_by_consumer
FROM ratings;

-- 5. CTE: Top 3 cuisines for low-budget students
WITH low_budget_student AS (
    SELECT "Consumer_ID" FROM consumers
    WHERE "Occupation" = 'Student' AND "Budget" = 'Low'
),
ranked_cuisines AS (
    SELECT cp."Consumer_ID",
           cp."Preferred_Cuisine",
           ROW_NUMBER() OVER (
               PARTITION BY cp."Consumer_ID"
               ORDER BY cp."Consumer_ID", cp."Preferred_Cuisine"
           ) AS rn
    FROM consumer_preferences cp
    JOIN low_budget_student lbs ON cp."Consumer_ID" = lbs."Consumer_ID"
)
SELECT "Consumer_ID", "Preferred_Cuisine"
FROM ranked_cuisines
WHERE rn <= 3
ORDER BY "Consumer_ID", rn;

-- 6. Lead function: Next rating for consumer U1008
WITH con_u1008 AS (
    SELECT *
    FROM ratings
    WHERE "Consumer_ID" = 'U1008'
)
SELECT "Restaurant_ID", "Overall_Rating",
    LEAD("Restaurant_ID") OVER (ORDER BY "Restaurant_ID") AS next_restaurant,
    LEAD("Overall_Rating") OVER (ORDER BY "Restaurant_ID") AS next_overall_rating
FROM con_u1008;

-- 7. Create view for highly rated Mexican restaurants
CREATE OR REPLACE VIEW highly_rated_mexican_restaurants AS
SELECT r."Restaurant_ID", r."Name", r."City", AVG(rt."Overall_Rating") AS avg_rating
FROM restaurants r
JOIN restaurant_cuisines rc ON r."Restaurant_ID" = rc."Restaurant_ID"
JOIN ratings rt ON r."Restaurant_ID" = rt."Restaurant_ID"
WHERE rc."Cuisine" = 'Mexican'
GROUP BY r."Restaurant_ID", r."Name", r."City"
HAVING AVG(rt."Overall_Rating") > 1.5;

-- 8. CTE: Mexican cuisine preferrers who haven't rated highly rated Mexican restaurants
WITH preferred_mexican_cuisine AS (
    SELECT c."Consumer_ID"
    FROM consumers c
    JOIN consumer_preferences cp ON cp."Consumer_ID" = c."Consumer_ID"
    WHERE cp."Preferred_Cuisine" = 'Mexican'
)
SELECT pmc."Consumer_ID"
FROM preferred_mexican_cuisine pmc
WHERE NOT EXISTS (
    SELECT 1
    FROM ratings rt
    JOIN highly_rated_mexican_restaurants hrmr ON rt."Restaurant_ID" = hrmr."Restaurant_ID"
    WHERE pmc."Consumer_ID" = rt."Consumer_ID"
)
ORDER BY pmc."Consumer_ID";

-- 9. PostgreSQL function instead of stored procedure
CREATE OR REPLACE FUNCTION get_restaurant_ratings_above_threshold(
    res_id INT,
    rating_threshold INT
)
RETURNS TABLE (
    "Consumer_ID" VARCHAR(20),
    "Overall_Rating" INT,
    "Food_Rating" INT,
    "Service_Rating" INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT rt."Consumer_ID", rt."Overall_Rating", rt."Food_Rating", rt."Service_Rating"
    FROM ratings rt
    WHERE rt."Restaurant_ID" = res_id
        AND rt."Overall_Rating" >= rating_threshold;
END;
$$;

-- 10. Top 2 highest-rated restaurants for each cuisine type
WITH highest_rated_restaurants AS (
    SELECT rc."Cuisine", r."Name", r."City", rt."Overall_Rating",
        DENSE_RANK() OVER (
            PARTITION BY rc."Cuisine"
            ORDER BY rt."Overall_Rating" DESC
        ) AS restaurant_rank
    FROM restaurants r
    JOIN restaurant_cuisines rc ON rc."Restaurant_ID" = r."Restaurant_ID"
    JOIN ratings rt ON rt."Restaurant_ID" = r."Restaurant_ID"
)
SELECT *
FROM highest_rated_restaurants
WHERE restaurant_rank <= 2;

-- 11. View and CTE: Top 5 consumers by average rating and their Mexican restaurant ratings
CREATE OR REPLACE VIEW consumer_average_ratings AS
SELECT "Consumer_ID", AVG("Overall_Rating") AS avg_overall_rating
FROM ratings
GROUP BY "Consumer_ID";

WITH top_five_consumer AS (
    SELECT "Consumer_ID", avg_overall_rating,
        ROW_NUMBER() OVER (ORDER BY avg_overall_rating DESC) AS consumer_rank
    FROM consumer_average_ratings
)
SELECT tfc."Consumer_ID", tfc.avg_overall_rating,
    COUNT(CASE WHEN rc."Cuisine" = 'Mexican' THEN 1 END) AS mexican_restaurant_rated
FROM top_five_consumer tfc
JOIN ratings rt ON tfc."Consumer_ID" = rt."Consumer_ID"
JOIN restaurant_cuisines rc ON rc."Restaurant_ID" = rt."Restaurant_ID"
WHERE consumer_rank <= 5
GROUP BY tfc."Consumer_ID", tfc.avg_overall_rating;

-- 12. PostgreSQL function for consumer segmentation and restaurant performance
CREATE OR REPLACE FUNCTION get_consumer_segment_and_restaurant_performance(
    con_id VARCHAR(20)
)
RETURNS TABLE (
    "Consumer_ID" VARCHAR(20),
    spending_segment TEXT,
    restaurant_name VARCHAR(255),
    overall_restaurant_rating INT,
    avg_restaurant_rating NUMERIC,
    performance_flag TEXT,
    restaurant_rank BIGINT
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        c."Consumer_ID",
        CASE 
            WHEN c."Budget" = 'Low' THEN 'Budget Conscious'
            WHEN c."Budget" = 'Medium' THEN 'Moderate Spender'
            WHEN c."Budget" = 'High' THEN 'Premium Spender'
            ELSE 'Unknown Budget'
        END AS spending_segment,
        r."Name" AS restaurant_name,
        rt."Overall_Rating" AS overall_restaurant_rating,
        avg_rating.avg_restaurant_rating,
        CASE
            WHEN rt."Overall_Rating" > avg_rating.avg_restaurant_rating THEN 'Above Average'
            WHEN rt."Overall_Rating" = avg_rating.avg_restaurant_rating THEN 'At Average'
            ELSE 'Below Average'
        END AS performance_flag,
        DENSE_RANK() OVER (
            PARTITION BY rt."Consumer_ID"
            ORDER BY rt."Overall_Rating" DESC
        ) AS restaurant_rank
    FROM consumers c
    JOIN ratings rt ON rt."Consumer_ID" = c."Consumer_ID"
    JOIN restaurants r ON r."Restaurant_ID" = rt."Restaurant_ID"
    JOIN (
        SELECT "Restaurant_ID", AVG("Overall_Rating") AS avg_restaurant_rating
        FROM ratings
        GROUP BY "Restaurant_ID"
    ) avg_rating ON avg_rating."Restaurant_ID" = r."Restaurant_ID"
    WHERE c."Consumer_ID" = con_id;
END;
$$;

CREATE DATABASE zomato_analysis;
USE zomato_analysis;
SELECT DATABASE();
SHOW TABLES;

CREATE TABLE zomato_restaurants (
    name VARCHAR(255),
    online_order VARCHAR(10),
    book_table VARCHAR(10),
    rate DECIMAL(3,2),
    votes INT,
    location VARCHAR(100),
    rest_type VARCHAR(255),
    cuisines TEXT,
    approx_cost_for_two INT,
    restaurant_category VARCHAR(100),
    listed_city VARCHAR(100)
);

DESCRIBE zomato_restaurants;


--  Total records----
SELECT COUNT(*) AS total_records
FROM zomato_restaurants;

--  Dataset overview--
SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT name) AS unique_restaurants,
    COUNT(DISTINCT location) AS unique_locations
FROM zomato_restaurants;

--  Missing values analysis--
SELECT
    COUNT(*) AS total_records,
SUM(CASE WHEN name IS NULL OR TRIM(name) = '' THEN 1 ELSE 0 END) AS missing_names,
SUM(CASE WHEN rate IS NULL OR TRIM(rate) = '' THEN 1 ELSE 0 END) AS missing_ratings,
SUM(CASE WHEN location IS NULL OR TRIM(location) = '' THEN 1 ELSE 0 END) AS missing_locations,
SUM(CASE WHEN cuisines IS NULL OR TRIM(cuisines) = '' THEN 1 ELSE 0 END) AS missing_cuisines,
SUM(CASE WHEN approx_cost_for_two IS NULL THEN 1 ELSE 0 END) AS missing_cost
FROM zomato_restaurants;

--  Table structure --
DESCRIBE zomato_restaurants;


CREATE OR REPLACE VIEW vw_zomato_cleaned AS
SELECT
    TRIM(name) AS name,
    TRIM(online_order) AS online_order,
    TRIM(book_table) AS book_table,

    CAST(NULLIF(TRIM(rate), '') AS DECIMAL(2,1)) AS rating,

    votes,
    TRIM(location) AS location,
    TRIM(rest_type) AS rest_type,
    TRIM(cuisines) AS cuisines,
    approx_cost_for_two,
    TRIM(restaurant_category) AS restaurant_category,
    TRIM(listed_city) AS listed_city
FROM zomato_restaurants;

--  Verify cleaned view --
SELECT *
FROM vw_zomato_cleaned
LIMIT 10;

--  Rating validation --
SELECT
    COUNT(*) AS total_records,
    COUNT(rating) AS valid_ratings,
    COUNT(*) - COUNT(rating) AS missing_ratings,
    ROUND(AVG(rating), 2) AS average_rating
FROM vw_zomato_cleaned;

--  Top 10 restaurant locations --
SELECT
    location,
    COUNT(*) AS total_restaurants
FROM vw_zomato_cleaned
GROUP BY location
ORDER BY total_restaurants DESC
LIMIT 10;

--  Restaurant category distribution --
SELECT
    restaurant_category,
    COUNT(*) AS total_restaurants,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM vw_zomato_cleaned), 2
    ) AS percentage
FROM vw_zomato_cleaned
GROUP BY restaurant_category
ORDER BY total_restaurants DESC;

--  Top 10 cuisine combinations --
SELECT
    cuisines,
    COUNT(*) AS restaurant_count
FROM vw_zomato_cleaned
GROUP BY cuisines
ORDER BY restaurant_count DESC
LIMIT 10;

-- Restaurant type analysis --
SELECT
    rest_type,
    COUNT(*) AS total_restaurants
FROM vw_zomato_cleaned
GROUP BY rest_type
ORDER BY total_restaurants DESC
LIMIT 10;

--  Online order availability --
SELECT
    online_order,
    COUNT(*) AS total_restaurants,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM vw_zomato_cleaned), 2
    ) AS percentage
FROM vw_zomato_cleaned
GROUP BY online_order;

-- Table booking availability --
SELECT
    book_table,
    COUNT(*) AS total_restaurants,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM vw_zomato_cleaned), 2
    ) AS percentage
FROM vw_zomato_cleaned
GROUP BY book_table;

-- Online order availability by location --
SELECT
    location,
    COUNT(*) AS total_restaurants,
    SUM(CASE WHEN online_order = 'Yes' THEN 1 ELSE 0 END)
        AS online_order_restaurants,
    ROUND(
        SUM(CASE WHEN online_order = 'Yes' THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*), 2
    ) AS online_order_percentage
FROM vw_zomato_cleaned
GROUP BY location
HAVING COUNT(*) >= 50
ORDER BY online_order_percentage DESC
LIMIT 10;

-- Rating distribution --
SELECT
    rating,
    COUNT(*) AS restaurant_count
FROM vw_zomato_cleaned
WHERE rating IS NOT NULL
GROUP BY rating
ORDER BY rating DESC;

--  Rating categories --
SELECT
    CASE
        WHEN rating >= 4.0 THEN 'Excellent'
        WHEN rating >= 3.5 THEN 'Good'
        WHEN rating >= 3.0 THEN 'Average'
        ELSE 'Below Average'
    END AS rating_category,
    COUNT(*) AS total_restaurants
FROM vw_zomato_cleaned
WHERE rating IS NOT NULL
GROUP BY rating_category
ORDER BY total_restaurants DESC;


-- Top 10 highly rated restaurants --
SELECT
    name,
    location,
    rating,
    votes
FROM vw_zomato_cleaned
WHERE rating >= 4.0
  AND votes >= 100
ORDER BY rating DESC, votes DESC
LIMIT 10;


-- Average rating by location--
SELECT
    location,
    COUNT(*) AS rated_restaurants,
    ROUND(AVG(rating), 2) AS average_rating
FROM vw_zomato_cleaned
WHERE rating IS NOT NULL
GROUP BY location
HAVING COUNT(*) >= 50
ORDER BY average_rating DESC;


-- Location ranking using DENSE_RANK --
WITH location_ranking AS (
    SELECT
        location,
        COUNT(*) AS rated_restaurants,
        ROUND(AVG(rating), 2) AS average_rating
    FROM vw_zomato_cleaned
    WHERE rating IS NOT NULL
    GROUP BY location
    HAVING COUNT(*) >= 50
)
SELECT
    location,
    rated_restaurants,
    average_rating,
    DENSE_RANK() OVER (
        ORDER BY average_rating DESC
    ) AS location_rank
FROM location_ranking
ORDER BY location_rank;

-- Average cost by restaurant category --
SELECT
    restaurant_category,
    COUNT(*) AS total_restaurants,
    ROUND(AVG(approx_cost_for_two), 2) AS average_cost
FROM vw_zomato_cleaned
WHERE approx_cost_for_two IS NOT NULL
GROUP BY restaurant_category
ORDER BY average_cost DESC;


-- Restaurant price segments --
SELECT
    CASE
        WHEN approx_cost_for_two < 300 THEN 'Budget'
        WHEN approx_cost_for_two BETWEEN 300 AND 700 THEN 'Moderate'
        ELSE 'Premium'
    END AS price_category,
    COUNT(*) AS total_restaurants
FROM vw_zomato_cleaned
WHERE approx_cost_for_two IS NOT NULL
GROUP BY price_category
ORDER BY total_restaurants DESC;


-- Price segment vs average rating --
SELECT
    CASE
        WHEN approx_cost_for_two < 300 THEN 'Budget'
        WHEN approx_cost_for_two BETWEEN 300 AND 700 THEN 'Moderate'
        ELSE 'Premium'
    END AS price_category,
    COUNT(*) AS total_restaurants,
    ROUND(AVG(rating), 2) AS average_rating
FROM vw_zomato_cleaned
WHERE rating IS NOT NULL
  AND approx_cost_for_two IS NOT NULL
GROUP BY price_category
ORDER BY average_rating DESC;

-- Restaurants above overall average rating --
SELECT
    name,
    location,
    rating,
    votes
FROM vw_zomato_cleaned
WHERE rating > (
    SELECT AVG(rating)
    FROM vw_zomato_cleaned
)
ORDER BY rating DESC, votes DESC
LIMIT 20;


-- Top 3 restaurants in each location--
WITH restaurant_ranking AS (
    SELECT
        name,
        location,
        rating,
        votes,
        DENSE_RANK() OVER (
            PARTITION BY location
            ORDER BY rating DESC
        ) AS restaurant_rank
    FROM vw_zomato_cleaned
    WHERE rating IS NOT NULL
      AND votes >= 100
)
SELECT
    name,
    location,
    rating,
    votes,
    restaurant_rank
FROM restaurant_ranking
WHERE restaurant_rank <= 3
ORDER BY location, restaurant_rank;


--  Most voted restaurants  --
SELECT
    name,
    location,
    votes,
    rating
FROM vw_zomato_cleaned
ORDER BY votes DESC
LIMIT 10;

--  Overall restaurant analytics summary --
SELECT
    COUNT(*) AS total_restaurants,
    COUNT(DISTINCT location) AS total_locations,
    ROUND(AVG(rating), 2) AS overall_average_rating,
    ROUND(AVG(approx_cost_for_two), 2) AS average_cost_for_two,

    SUM(CASE
        WHEN online_order = 'Yes' THEN 1 ELSE 0
    END) AS online_order_available,

    SUM(CASE
        WHEN book_table = 'Yes' THEN 1 ELSE 0
    END) AS table_booking_available

FROM vw_zomato_cleaned;	
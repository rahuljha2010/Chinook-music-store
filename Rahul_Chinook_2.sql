-- Objective Questions:

-- Objective 1: Does any table have missing values or duplicates? If yes how would you handle it ?

use chinook;
SELECT 'album' AS table_name, 'title' AS column_name, COUNT(*) AS null_count 
FROM album WHERE title IS NULL
UNION ALL
SELECT 'artist', 'name', COUNT(*) FROM artist WHERE name IS NULL
UNION ALL
SELECT 'customer', 'company', COUNT(*) FROM customer WHERE company IS NULL
UNION ALL
SELECT 'customer', 'address', COUNT(*) FROM customer WHERE address IS NULL
UNION ALL
SELECT 'customer', 'city', COUNT(*) FROM customer WHERE city IS NULL
UNION ALL
SELECT 'customer', 'state', COUNT(*) FROM customer WHERE state IS NULL
UNION ALL
SELECT 'customer', 'country', COUNT(*) FROM customer WHERE country IS NULL
UNION ALL
SELECT 'customer', 'postal_code', COUNT(*) FROM customer WHERE postal_code IS NULL
UNION ALL
SELECT 'customer', 'phone', COUNT(*) FROM customer WHERE phone IS NULL
UNION ALL
SELECT 'customer', 'fax', COUNT(*) FROM customer WHERE fax IS NULL
UNION ALL
SELECT 'employee', 'title', COUNT(*) FROM employee WHERE title IS NULL
UNION ALL
SELECT 'employee', 'reports_to', COUNT(*) FROM employee WHERE reports_to IS NULL
UNION ALL
SELECT 'employee', 'birthdate', COUNT(*) FROM employee WHERE birthdate IS NULL
UNION ALL
SELECT 'employee', 'hire_date', COUNT(*) FROM employee WHERE hire_date IS NULL
UNION ALL
SELECT 'employee', 'address', COUNT(*) FROM employee WHERE address IS NULL
UNION ALL
SELECT 'genre', 'name', COUNT(*) FROM genre WHERE name IS NULL
UNION ALL
SELECT 'invoice', 'billing_address', COUNT(*) FROM invoice WHERE billing_address IS NULL
UNION ALL
SELECT 'invoice', 'billing_city', COUNT(*) FROM invoice WHERE billing_city IS NULL
UNION ALL
SELECT 'invoice', 'billing_state', COUNT(*) FROM invoice WHERE billing_state IS NULL
UNION ALL
SELECT 'invoice', 'billing_country', COUNT(*) FROM invoice WHERE billing_country IS NULL
UNION ALL
SELECT 'invoice', 'billing_postal_code', COUNT(*) FROM invoice WHERE billing_postal_code IS NULL
UNION ALL
SELECT 'track', 'album_id', COUNT(*) FROM track WHERE album_id IS NULL
UNION ALL
SELECT 'track', 'genre_id', COUNT(*) FROM track WHERE genre_id IS NULL
UNION ALL
SELECT 'track', 'composer', COUNT(*) FROM track WHERE composer IS NULL
UNION ALL
SELECT 'media_type', 'name', COUNT(*) FROM media_type WHERE name IS NULL
UNION ALL
SELECT 'playlist', 'name', COUNT(*) FROM playlist WHERE name IS NULL;

SET SQL_SAFE_UPDATES = 0;


UPDATE customer SET company='Unknown' WHERE company is NULL;
UPDATE customer SET state='Unknown' WHERE state IS NULL;
UPDATE customer SET postal_code='Unknown' WHERE postal_code IS NULL;
UPDATE customer SET phone='Unknown' WHERE phone IS NULL;
UPDATE customer SET fax='Unknown' WHERE fax IS NULL;
UPDATE track SET composer='Unknown' WHERE composer is NULL;

SET SQL_SAFE_UPDATES = 1;

SELECT title, artist_id, COUNT(*)
FROM album
GROUP BY title, artist_id
HAVING COUNT(*)>1;


SELECT phone, email, COUNT(*)
FROM employee
GROUP BY phone, email
HAVING COUNT(*)>1;

SELECT name, COUNT(*)
FROM genre
GROUP BY name
HAVING COUNT(*)>1;


SELECT invoice_id, track_id, unit_price, quantity, COUNT(*) 
FROM invoice_line
GROUP BY invoice_id, track_id, unit_price, quantity
HAVING COUNT(*) > 1;

SELECT name, COUNT(*)
FROM media_type
GROUP BY name
HAVING COUNT(*) > 1;

SELECT name, COUNT(*)
FROM playlist
GROUP BY name
HAVING COUNT(*) > 1;

SELECT name, album_id, media_type_id, genre_id, composer, milliseconds, bytes,
       unit_price, COUNT(*)
FROM track
GROUP BY name, album_id, media_type_id, genre_id, composer, milliseconds, bytes,
       unit_price
HAVING COUNT(*) > 1;

WITH duplicates AS (
    SELECT invoice_line_id,
           ROW_NUMBER() OVER (PARTITION BY invoice_id, track_id, unit_price, quantity ORDER BY invoice_line_id) AS row_num
    FROM invoice_line
)
DELETE FROM invoice_line WHERE invoice_line_id IN (
    SELECT invoice_line_id FROM duplicates WHERE row_num > 1
);


WITH duplicates as(
    SELECT
        playlist_id,
        ROW_NUMBER() OVER (PARTITION BY name ORDER BY playlist_id) as row_num
    FROM playlist
)
DELETE FROM playlist WHERE playlist_id IN(
    SELECT playlist_id
    FROM duplicates
    WHERE row_num>1
);

-- Objective 2: Find the top-selling tracks and top artist in the USA and identify their most famous genres.

SELECT
    t.name,
    COUNT(*) as track_count
FROM invoice_line il
JOIN invoice i on il.invoice_id=i.invoice_id
JOIN customer c on c.customer_id=i.customer_id
JOIN track t on t.track_id=il.track_id
WHERE c.country='USA'
GROUP BY t.name
ORDER BY track_count DESC;

SELECT 
    ar.name AS artist_name,
    COUNT(*) AS total_sales
FROM invoice_line il
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN customer c ON c.customer_id = i.customer_id
JOIN track t ON t.track_id = il.track_id
JOIN album al ON al.album_id = t.album_id
JOIN artist ar ON ar.artist_id = al.artist_id
WHERE c.country = 'USA'
GROUP BY ar.name
ORDER BY total_sales DESC;

SELECT 
    g.name AS genre,
    COUNT(*) AS total_sales
FROM invoice_line il
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN customer c ON c.customer_id = i.customer_id
JOIN track t ON t.track_id = il.track_id
JOIN genre g ON g.genre_id = t.genre_id
WHERE c.country = 'USA'
GROUP BY g.name
ORDER BY total_sales DESC;

SELECT * 
FROM 
(SELECT t.name AS track, a.name AS artist, g.name AS genre, SUM(il.quantity) AS total_sold,
dense_rank() over(order by SUM(il.quantity) DESC) as rnk
FROM invoice_line il
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN album al ON t.album_id = al.album_id
JOIN artist a ON al.artist_id = a.artist_id
JOIN genre g ON t.genre_id = g.genre_id
WHERE i.billing_country = 'USA'
GROUP BY t.name, a.name, g.name) rs 
WHERE rnk <= 10;

-- Objective 3: What is the customer demographic breakdown (age, gender, location) of Chinook's customer base?

-- Number of customers countrywise

SELECT DISTINCT country, 
count(*) over(partition by country) as country_wise_customers
FROM customer 
ORDER BY country_wise_customers DESC; 

-- Number of customers citywise
SELECT DISTINCT city,
count(*) over(partition by city) as city_wise_customers
FROM customer
ORDER BY city_wise_customers DESC;

-- Overall customers

SELECT DISTINCT country, city,
count(*) over(partition by country, city) as total_customers
FROM customer
ORDER BY total_customers DESC, country, city; 

-- Objective 4: Calculate the total revenue and number of invoices for each country, state, and city

-- Revenue vs Country

SELECT c.country,
    SUM(il.unit_price * il.quantity) AS total_revenue,
    COUNT(il.invoice_id) AS n_invoices
FROM invoice I JOIN invoice_line il ON il.invoice_id = i.invoice_id JOIN customer c ON c.customer_id = i.customer_id
GROUP BY c.country
ORDER BY total_revenue DESC, n_invoices DESC;

-- Revnue vs City

SELECT 
    city,
    SUM(il.unit_price * il.quantity) AS total_revenue, 
    COUNT(il.invoice_id) AS n_invoices
FROM  invoice I JOIN  invoice_line il ON il.invoice_id = i.invoice_id  JOIN customer c ON c.customer_id = i.customer_id        
GROUP BY city
ORDER BY total_revenue DESC, n_invoices DESC;

-- Revenue vs. State
SELECT 
	state,
    SUM(il.unit_price * il.quantity) AS total_revenue, 
    COUNT(il.invoice_id) AS n_invoices
FROM  invoice I JOIN  invoice_line il ON il.invoice_id = i.invoice_id  JOIN customer c ON c.customer_id = i.customer_id        
GROUP BY state
ORDER BY total_revenue DESC, n_invoices DESC;

-- Objective 5: Find the top 5 customers by total revenue in each country

WITH ranked_customers AS (
    SELECT
        c.customer_id,
        CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
        c.country,
        SUM(il.unit_price * il.quantity) AS total_revenue,
        dense_rank() OVER (PARTITION BY c.country ORDER BY SUM((il.unit_price * il.quantity)) DESC) AS rnk
    FROM invoice i JOIN invoice_line il ON i.invoice_id = il.invoice_id 
    JOIN customer c ON i.customer_id = c.customer_id
    GROUP BY c.customer_id, customer_name, c.country
)
SELECT customer_id, customer_name, country, total_revenue, rnk
FROM ranked_customers
WHERE rnk <= 5
ORDER BY total_revenue DESC, country;

-- Objective 6: Identify the top-selling track for each customer

WITH ranked_tracks AS (
    SELECT 
        c.customer_id,
        c.first_name,
        c.last_name,
        t.track_id,
        t.name AS track_name,
        SUM(il.quantity) AS total_sales
    FROM 
        customer c
    JOIN 
        invoice i ON i.customer_id = c.customer_id
    JOIN 
        invoice_line il ON il.invoice_id = i.invoice_id
    JOIN 
        track t ON t.track_id = il.track_id
    GROUP BY 
        c.customer_id,
        c.first_name,
        c.last_name,
        t.track_id,
        t.name
)
SELECT 
    customer_id,
    first_name,
    last_name,
    track_id,
    track_name,
    total_sales
FROM 
    ranked_tracks
ORDER BY 
    total_sales DESC;

-- Objective 7: Are there any patterns or trends in customer purchasing behavior (e.g., frequency of purchases, preferred payment methods, average order value)?

-- Frequency: Count invoices per customer per time period

SELECT
		c.customer_id,
		CONCAT(c.first_name, ' ', c.last_name) as full_name,
		YEAR(i.invoice_date) AS year,
		COUNT(i.invoice_id) AS purchase_count
FROM
		customer c
		INNER JOIN invoice i ON c.customer_id = i.customer_id
GROUP BY 
		c.customer_id, full_name, year
ORDER BY 
		c.customer_id, year;
        
-- Average Order Value (AOV): AVG(total) per customer. 
        
select customer_id, 
avg(total) as avg_order_value
from invoice
group by customer_id
order by customer_id; 
      
-- Frquency + AOV
        
SELECT customer_id, COUNT(invoice_id) AS num_purchases, AVG(total) AS avg_order_value
FROM invoice
GROUP BY customer_id; 

-- Invoice Count Monthly
select count(invoice_id) as daily_invoice_count, extract(YEAR_MONTH from invoice_date), avg(total) as monthly_avg_total, sum(total) as monthly_sum_total
from invoice
group by extract(YEAR_MONTH from invoice_date)
order by extract(YEAR_MONTH from invoice_date);

-- Objective 8: What is the customer churn rate?

WITH last_purchase AS (
    SELECT 
        customer_id, 
        MAX(invoice_date) AS last_order_date
    FROM invoice
    GROUP BY customer_id
),
status_flag AS (
    SELECT 
        customer_id,
        CASE 
            WHEN last_order_date < DATE_SUB((SELECT MAX(invoice_date) FROM invoice), INTERVAL 6 MONTH)
            THEN 'Churned'
            ELSE 'Active'
        END AS status
    FROM last_purchase
),
status_count AS (
    SELECT 
        status, COUNT(*) AS statuscount
    FROM status_flag
    GROUP BY status
),
totalcustomer AS (
    SELECT COUNT(*) AS total_customer 
    FROM status_flag
),
Final_table as 
(
SELECT 
    s.status, 
    ROUND(s.statuscount * 100.0 / t.total_customer, 2) AS percentage
FROM status_count s
CROSS JOIN totalcustomer t
)
SELECT status, percentage
FROM Final_table
WHERE status = 'Churned'

-- Objective 9: Calculate the percentage of total sales contributed by each genre in the USA and identify the best-selling genres and artists.

WITH genre_counts AS (
SELECT 
g.name AS genre_name,
COUNT(g.genre_id) AS genre_count
FROM 
customer c
INNER JOIN invoice i ON c.customer_id = i.customer_id
INNER JOIN invoice_line il ON i.invoice_id = il.invoice_id
INNER JOIN track t ON il.track_id = t.track_id
INNER JOIN genre g ON t.genre_id = g.genre_id
WHERE 
c.country = 'USA'
GROUP BY 
g.name
),
total_count AS (
    SELECT 
        COUNT(g.genre_id) AS total_count
    FROM 
        customer c
        INNER JOIN invoice i ON c.customer_id = i.customer_id
        INNER JOIN invoice_line il ON i.invoice_id = il.invoice_id
        INNER JOIN track t ON il.track_id = t.track_id
        INNER JOIN genre g ON t.genre_id = g.genre_id
    WHERE 
        c.country = 'USA'
)

SELECT 
    gc.genre_name,
    gc.genre_count,
    (gc.genre_count * 100 / tc.total_count) AS percentage
FROM 
    genre_counts gc
    CROSS JOIN total_count tc
ORDER BY 
    gc.genre_count DESC;

WITH artist_sales AS (
    SELECT 
        a.name AS artist_name,
        SUM(il.unit_price * il.quantity) AS artist_revenue
    FROM invoice i
    JOIN invoice_line il ON i.invoice_id = il.invoice_id
    JOIN track t ON il.track_id = t.track_id
    JOIN album al ON t.album_id = al.album_id
    JOIN artist a ON al.artist_id = a.artist_id
    WHERE i.billing_country = 'USA'
    GROUP BY a.name
)
SELECT artist_name, artist_revenue
FROM artist_sales
ORDER BY artist_revenue DESC
LIMIT 5;

-- Objective 10: Find customers who have purchased tracks from at least 3 different genres

SELECT 
	c.customer_id, 
	CONCAT(c.first_name, ' ',  c.last_name) as full_name, 
	COUNT(DISTINCT g.genre_id) AS genre_count
FROM customer c
	JOIN invoice i ON c.customer_id = i.customer_id
	JOIN invoice_line il ON i.invoice_id = il.invoice_id
	JOIN track t ON il.track_id = t.track_id
	JOIN genre g ON t.genre_id = g.genre_id
GROUP BY c.customer_id, full_name
HAVING genre_count >= 3
ORDER BY genre_count DESC, customer_id;

-- Objective 11: Rank genres based on their sales performance in the USA

SELECT 
	g.name AS genre, 
	SUM(il.unit_price * il.quantity) AS revenue,
	DENSE_RANK() OVER (ORDER BY SUM(il.unit_price * il.quantity) DESC) AS rnk
FROM invoice_line il
	JOIN invoice i ON il.invoice_id = i.invoice_id
	JOIN track t ON il.track_id = t.track_id
	JOIN genre g ON t.genre_id = g.genre_id
WHERE i.billing_country = 'USA'
GROUP BY g.name;

-- Objective 12: Identify customers who have not made a purchase in the last 3 months

WITH latest_purchase as
(
SELECT max(invoice_date) as latest_purchase
FROM invoice
),
customer_latest_order as 
(
SELECT customer_id, max(invoice_date) as customer_latest_purchase
FROM invoice 
GROUP BY customer_id
),
3_months_difference as 
(
SELECT DATE_SUB(latest_purchase, INTERVAL 3 MONTH) as last_three_months
FROM latest_purchase
)
SELECT c.customer_id, c.first_name, c.last_name
FROM customer c
JOIN customer_latest_order clo 
ON c.customer_id = clo.customer_id
CROSS JOIN 3_months_difference tmd
WHERE clo.customer_latest_purchase < tmd.last_three_months
ORDER BY c.customer_id;

-- Subjective Questions:

-- Subjective 1: Recommend the three albums from the new record label that should be prioritised for advertising and promotion in the USA based on genre sales analysis.

-- Approach:
-- Find the top-selling genres in the USA.
-- Identify the albums within those genres with the highest sales.
-- Recommend the top 3 albums.

SELECT album, artist, genre, revenue, rnk
FROM (
SELECT al.title AS album, ar.name AS artist, g.name AS genre,
       SUM(il.unit_price * il.quantity) AS revenue,
       dense_rank() over(order by SUM(il.unit_price * il.quantity) DESC) as rnk
FROM invoice_line il
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN album al ON t.album_id = al.album_id
JOIN artist ar ON al.artist_id = ar.artist_id
JOIN genre g ON t.genre_id = g.genre_id
WHERE i.billing_country = 'USA'
GROUP BY al.album_id, al.title, ar.name, g.name) rs;

-- Subjective 2: Determine the top-selling genres in countries other than the USA and identify any commonalities or differences.

SELECT g.name AS genre, 
       SUM(il.unit_price * il.quantity) AS revenue,
       dense_rank() over(order by SUM(il.unit_price * il.quantity) DESC) as rnk
FROM invoice_line il
JOIN invoice i ON il.invoice_id = i.invoice_id
JOIN track t ON il.track_id = t.track_id
JOIN genre g ON t.genre_id = g.genre_id
JOIN customer c ON c.customer_id = i.customer_id
WHERE i.billing_country <> 'USA'
GROUP BY g.name;

-- Subjective 3: Customer Purchasing Behavior Analysis: How do the purchasing habits (frequency, basket size, spending amount) of long-term customers differ from those of new customers? What insights can these patterns provide about customer loyalty and retention strategies?

 -- CTE to calculate customer-related metrics such as last purchase date, first purchase date, total spent, items bought, frequency, and the number of days a customer has been active.
WITH cte AS (
    SELECT 
        i.customer_id, 
        MAX(invoice_date) AS last_purchase_date, 
        MIN(invoice_date) AS first_purchase_date,
        SUM(total) AS total_spent, 
        SUM(quantity) AS items_bought, 
        COUNT(i.customer_id) AS frequency,
        ABS(TIMESTAMPDIFF(DAY, MAX(invoice_date), MIN(invoice_date))) AS customer_since_days
    FROM invoice i
    LEFT JOIN invoice_line il ON il.invoice_id = i.invoice_id
    LEFT JOIN customer c ON c.customer_id = i.customer_id
    GROUP BY i.customer_id
),
-- CTE to classify customers into 'Long Term' or 'Short Term' based on their active days compared to the average customer active days.
long_short_term AS (
    SELECT 
        total_spent, 
        items_bought, 
        frequency,
        CASE
            WHEN customer_since_days > (SELECT AVG(customer_since_days) AS average_days FROM cte) 
            THEN 'Long Term' 
            ELSE 'Short Term' 
        END AS term
    FROM cte
)
-- Final selection of the sum of total spent, items bought, and the count of customers, grouped by the classification of 'Long Term' or 'Short Term'.
SELECT 
    term, 
    AVG(total_spent) AS aveerage_spending, 
    AVG(items_bought) AS average_basket_size, 
    COUNT(frequency) AS number_of_customers 
FROM long_short_term 
GROUP BY term;

-- Subjective 4: Product Affinity Analysis: Which music genres, artists, or albums are frequently purchased together by customers? How can this information guide product recommendations and cross-selling initiatives?

-- Requires market basket analysis (invoice_id groups)

-- Genre Affinity (Different)

SELECT 
    g1.name AS genre_1, 
    g2.name AS genre_2, 
    COUNT(*) AS times_bought_together
FROM invoice_line il1
JOIN invoice_line il2 
    ON il1.invoice_id = il2.invoice_id 
   AND il1.track_id < il2.track_id
JOIN track t1 ON il1.track_id = t1.track_id
JOIN track t2 ON il2.track_id = t2.track_id
JOIN genre g1 ON t1.genre_id = g1.genre_id
JOIN genre g2 ON t2.genre_id = g2.genre_id
WHERE g1.genre_id <> g2.genre_id
GROUP BY g1.name, g2.name
ORDER BY times_bought_together DESC
LIMIT 10;

-- Artist Affinity (Same or different)

SELECT 
    ar1.name AS artist_1, 
    ar2.name AS artist_2, 
    COUNT(*) AS times_bought_together
FROM invoice_line il1
JOIN invoice_line il2 
    ON il1.invoice_id = il2.invoice_id 
   AND il1.track_id < il2.track_id
JOIN track t1 ON il1.track_id = t1.track_id
JOIN track t2 ON il2.track_id = t2.track_id
JOIN album al1 ON t1.album_id = al1.album_id
JOIN album al2 ON t2.album_id = al2.album_id
JOIN artist ar1 ON al1.artist_id = ar1.artist_id
JOIN artist ar2 ON al2.artist_id = ar2.artist_id
GROUP BY ar1.name, ar2.name
ORDER BY times_bought_together DESC
LIMIT 10;

-- Album Affinity (Different)

SELECT 
    al1.title AS album_1, 
    al2.title AS album_2, 
    COUNT(*) AS times_bought_together
FROM invoice_line il1
JOIN invoice_line il2 
    ON il1.invoice_id = il2.invoice_id 
   AND il1.track_id < il2.track_id
JOIN track t1 ON il1.track_id = t1.track_id
JOIN track t2 ON il2.track_id = t2.track_id
JOIN album al1 ON t1.album_id = al1.album_id
JOIN album al2 ON t2.album_id = al2.album_id
WHERE al1.album_id <> al2.album_id
GROUP BY al1.title, al2.title
ORDER BY times_bought_together DESC
LIMIT 10;

-- Subjective 5: Regional Market Analysis: Do customer purchasing behaviors and churn rates vary across different geographic regions or store locations? How might these correlate with local demographic or economic factors?

SELECT billing_country as Region,
       COUNT(DISTINCT customer_id) AS num_customers,
       SUM(total) AS revenue,
       AVG(total) AS avg_order_value,
       COUNT(invoice_id) / COUNT(DISTINCT customer_id) AS avg_frequency
FROM invoice
GROUP BY billing_country
ORDER BY revenue DESC; 

WITH last_purchase AS (
    SELECT
        customer_id,
        billing_country AS region,
        MAX(invoice_date) AS last_order_date
    FROM invoice
    GROUP BY customer_id, billing_country
),
churned_customers AS (
    SELECT 
        region,
        COUNT(customer_id) AS churned_count  
    FROM last_purchase
    WHERE last_order_date < DATE_SUB('2020-12-30', INTERVAL 6 MONTH)
    GROUP BY region
)
SELECT 
    l.region, 
    COUNT(DISTINCT l.customer_id) AS total_customers,  
    COALESCE((SELECT churned_count FROM churned_customers c WHERE c.region = l.region),0) AS churned_customers,
    ROUND((COALESCE((SELECT churned_count FROM churned_customers c WHERE c.region = l.region),0)/COUNT(DISTINCT l.customer_id))*100,2) AS churn_rate
FROM last_purchase l
GROUP BY l.region
ORDER BY churned_customers DESC;

-- Subjective 6:Customer Risk Profiling: Based on customer profiles (age, gender, location, purchase history), which customer segments are more likely to churn or pose a higher risk of reduced spending? What factors contribute to this risk?

WITH purchase_data AS (
    SELECT
        customer_id,
        COUNT(invoice_id) AS total_purchases,
        DATEDIFF(MAX(invoice_date), MIN(invoice_date)) AS total_days_between_first_last,
        NULLIF(COUNT(invoice_id) - 1, 0) AS purchase_intervals,
        SUM(total) AS total_spent,
        ROUND(DATEDIFF(MAX(invoice_date), MIN(invoice_date)) / NULLIF(COUNT(invoice_id) - 1, 1), 2) AS avg_days_between_purchases,
        MAX(invoice_date) AS last_order_date
    FROM invoice
    GROUP BY customer_id
),
customer_segments AS (
    SELECT
        p.customer_id,
        p.total_purchases,
        p.avg_days_between_purchases,
        CASE 
            WHEN p.avg_days_between_purchases <= 180 THEN 'High Frequency'
            WHEN p.avg_days_between_purchases BETWEEN 181 AND 280 THEN 'Moderate Frequency'
            ELSE 'Low Frequency'
        END AS purchase_frequency_segment,
        p.total_spent,
        CASE 
            WHEN p.total_spent >= 106.00 OR p.total_purchases >= 13 THEN 'High Value'
            WHEN p.total_spent BETWEEN 68.00 AND 106.00 OR p.total_purchases BETWEEN 9 AND 13 THEN 'Moderate Value'
            ELSE 'Low Value'
        END AS spending_segment,
        p.last_order_date,
        CASE 
            WHEN p.last_order_date < DATE_SUB('2020-12-30', INTERVAL 6 MONTH) THEN 'Churned'
            WHEN p.last_order_date BETWEEN DATE_SUB('2020-12-30', INTERVAL 6 MONTH) AND DATE_SUB('2020-12-30', INTERVAL 3 MONTH) THEN 'At Risk'
            ELSE 'Active'
        END AS churn_status
    FROM purchase_data p
),
Churned_percent as 
(
SELECT 
    churn_status,
    COUNT(*) AS customer_count,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM customer_segments), 2) AS percentage_of_customers
FROM customer_segments
GROUP BY churn_status
ORDER BY percentage_of_customers DESC
)
SELECT 
    customer_id,
    total_purchases,
    avg_days_between_purchases,
    purchase_frequency_segment,
    total_spent,
    spending_segment,
    last_order_date,
    churn_status
FROM customer_segments;

-- Subjective 7: Customer Lifetime Value Modeling: How can you leverage customer data (tenure, purchase history, engagement) to predict the lifetime value of different customer segments? This could inform targeted marketing and loyalty program strategies. Can you observe any common characteristics or purchase patterns among customers who have stopped purchasing?

WITH purchase_data AS (
    SELECT
        customer_id,
        COUNT(invoice_id) AS total_purchases,
        DATEDIFF(MAX(invoice_date), MIN(invoice_date)) AS total_days_between_first_last,
        NULLIF(COUNT(invoice_id) - 1, 0) AS purchase_intervals,
        SUM(total) AS total_spent,
        ROUND(DATEDIFF(MAX(invoice_date), MIN(invoice_date)) / NULLIF(COUNT(invoice_id) - 1, 1), 2) AS avg_days_between_purchases,
        MAX(invoice_date) AS last_order_date
    FROM invoice
    GROUP BY customer_id
),
customer_segments AS (
    SELECT
        p.customer_id,
        p.total_purchases,
        p.avg_days_between_purchases,
        CASE 
            WHEN p.avg_days_between_purchases <= 180 THEN 'High Frequency'
            WHEN p.avg_days_between_purchases BETWEEN 181 AND 280 THEN 'Moderate Frequency'
            ELSE 'Low Frequency'
        END AS purchase_frequency_segment,
        p.total_spent,
        CASE 
            WHEN p.total_spent >= 106.00 OR p.total_purchases >= 13 THEN 'High Value'
            WHEN p.total_spent BETWEEN 68.00 AND 106.00 OR p.total_purchases BETWEEN 9 AND 13 THEN 'Moderate Value'
            ELSE 'Low Value'
        END AS spending_segment,
        p.last_order_date,
        CASE 
            WHEN p.last_order_date < DATE_SUB('2020-12-30', INTERVAL 6 MONTH) THEN 'Churned'
            WHEN p.last_order_date BETWEEN DATE_SUB('2020-12-30', INTERVAL 6 MONTH) AND DATE_SUB('2020-12-30', INTERVAL 3 MONTH) THEN 'At Risk'
            ELSE 'Active'
        END AS churn_status
    FROM purchase_data p
)
SELECT 
    customer_id,
    total_purchases,
    avg_days_between_purchases,
    purchase_frequency_segment,
    total_spent,
    spending_segment,
    last_order_date,
    churn_status
FROM customer_segments;

-- Subjective 10: How can you alter the "Albums" table to add a new column named "ReleaseYear" of type INTEGER to store the release year of each album?

ALTER TABLE album
ADD COLUMN ReleaseYear INT;

DESCRIBE album;

-- Subjective 11: Chinook is interested in understanding the purchasing behavior of customers based on their geographical location. They want to know the average total amount spent by customers from each country, along with the number of customers and the average number of tracks purchased per customer. Write an SQL query to provide this information.

WITH customer_spending AS (
    SELECT 
        i.customer_id,
        c.country,
        SUM(i.total) AS total_spent_by_customer
    FROM invoice i
    JOIN customer c ON i.customer_id = c.customer_id
    GROUP BY i.customer_id, c.country
),
country_inf AS (
    SELECT 
        country,
        COUNT(DISTINCT customer_id) AS total_customers,
        AVG(total_spent_by_customer) AS avg_spent_per_customer
    FROM customer_spending
    GROUP BY country
)
SELECT 
    ci.country,
    ci.total_customers,
    (COUNT(il.track_id) / ci.total_customers) AS avg_tracks_purchased_per_customer,
    ci.avg_spent_per_customer
FROM country_inf ci
JOIN invoice i ON ci.country = i.billing_country
JOIN invoice_line il ON i.invoice_id = il.invoice_id
GROUP BY ci.country, ci.total_customers, ci.avg_spent_per_customer
ORDER BY ci.avg_spent_per_customer DESC;







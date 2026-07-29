CREATE DATABASE ecom_project;

ALTER TABLE customers 
MODIFY COLUMN signup_date DATE;

ALTER TABLE orders 
MODIFY COLUMN order_date DATE;

ALTER TABLE cohort_retention
MODIFY COLUMN cohort_month DATE;

DESCRIBE customers;
ALTER TABLE customers
ADD PRIMARY KEY (customer_id);

DESCRIBE orders;
ALTER TABLE orders
ADD PRIMARY KEY (order_id);

DESCRIBE products;
ALTER TABLE products
ADD PRIMARY KEY (product_id);

ALTER TABLE orders 
ADD CONSTRAINT fk_orders_customer 
FOREIGN KEY (customer_id) REFERENCES customers(customer_id);

ALTER TABLE order_items 
ADD CONSTRAINT fk_items_order 
FOREIGN KEY (order_id) REFERENCES orders(order_id);

ALTER TABLE order_items 
ADD CONSTRAINT fk_items_product 
FOREIGN KEY (product_id) REFERENCES products(product_id);

DESCRIBE order_items;
ALTER TABLE order_items
ADD PRIMARY KEY (order_item_id);

-- Q1) Net Revenue, Total Orders, Average Order Value for completed orders and Return Rate against all orders
SELECT ROUND(SUM(CASE WHEN order_status = 'Completed' THEN quantity * unit_price * ((100 - discount_pct)/100) ELSE 0 END), 2) AS Revenue,
		COUNT(DISTINCT CASE WHEN order_status = 'Completed' THEN oi.order_id ELSE 0 END) AS Total_orders,
        COUNT(DISTINCT CASE WHEN order_status = 'Returned' THEN oi.order_id ELSE 0 END) AS Returned_orders,
        ROUND(SUM(CASE WHEN order_status = 'Completed' THEN quantity * unit_price * ((100 - discount_pct)/100) ELSE 0 END)/COUNT(DISTINCT CASE WHEN order_status = 'Completed' THEN oi.order_id ELSE 0 END) , 2) AS AOV,
        ROUND((COUNT(DISTINCT CASE WHEN order_status = 'Returned' THEN oi.order_id ELSE 0 END) / COUNT(DISTINCT oi.order_id)) * 100, 2) AS return_pct
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id;

-- Q2) for each product category, find the top 3 products by revenue
WITH T AS (SELECT product_name, category, ROUND(SUM(quantity * oi.unit_price * (100 - discount_pct)/100), 2) AS Revenue,
	DENSE_RANK() OVER(PARTITION BY category ORDER BY SUM(quantity * oi.unit_price * (100 - discount_pct)/100) DESC) AS rnk
FROM order_items oi 
JOIN products p ON p.product_id = oi.product_id
JOIN orders o ON o.order_id = oi.order_id
WHERE order_status = 'Completed'
GROUP BY product_name, category)
SELECT * 
FROM T 
WHERE rnk <=3;

-- Q3) monthly revenue alongside a running total, a 3-month moving average, and the % change from the previous month.
WITH T AS (SELECT DATE_FORMAT(order_date, '%y-%m') as date_sort, 
		DATE_FORMAT(order_date, '%M %y') AS `year_month`,
		ROUND(SUM(quantity * oi.unit_price * (100 - discount_pct)/100), 2) AS Revenue
FROM order_items oi
JOIN orders o ON o.order_id = oi.order_id
WHERE order_status = 'Completed'
GROUP BY date_sort, `year_month`)
SELECT `year_month`, Revenue,
		ROUND(SUM(Revenue) OVER(ORDER BY date_sort ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW), 2) AS Running_total,
        ROUND(AVG(Revenue) OVER(ORDER BY date_sort ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS three_month_avg,
        ROUND((Revenue - LAG(Revenue) OVER(ORDER BY date_sort)) * 100/(LAG(Revenue) OVER(ORDER BY date_sort)) , 2) AS revenue_change
FROM T;

-- Q4) For each month, show what % of that month's total revenue came from each product category
-- was earlier creating only 1 cte and then was confused how to join. now took 2 ctes and then understood the joining
WITH monthly AS (SELECT DATE_FORMAT(order_date, '%Y-%m') AS `year_month`,	
		ROUND(SUM(quantity * oi.unit_price * (100 - discount_pct)/100), 2) AS Revenue_month
FROM orders o 
JOIN order_items oi ON oi.order_id = o.order_id
WHERE order_status = 'Completed'
GROUP by `year_month`),
cat_month AS (SELECT DATE_FORMAT(order_date, '%Y-%m') AS `year_month`,	
		ROUND(SUM(quantity * oi.unit_price * (100 - discount_pct)/100), 2) AS Revenue_cat,
        category
FROM orders o 
JOIN order_items oi ON oi.order_id = o.order_id
JOIN products p ON p.product_id = oi.product_id
WHERE order_status = 'Completed'
GROUP by `year_month`, category)
SELECT c.`year_month`, category, Revenue_cat, Revenue_month, ROUND((Revenue_cat * 100/Revenue_month), 2) as cat_pct_total
FROM cat_month c
JOIN monthly m ON m.`year_month` = c.`year_month`
ORDER BY `year_month`, cat_pct_total DESC;

-- Q5) products above the category average
SELECT  category, product_name, unit_price
FROM products p
Where unit_price >= (SELECT AVG(unit_price) 
FROM products p2
where p2.category = p.category)
ORDER BY unit_price DESC;

-- better method
SELECT product_id, product_name, category, unit_price, (SELECT ROUND(AVG(p1.unit_price), 2) FROM products p1 WHERE p1.category = p.category) AS category_avg
FROM products p
WHERE unit_price > (SELECT AVG(unit_price)
						FROM products p2
                        WHERE p2.category = p.category)
ORDER BY unit_price DESC;

-- Q6) find their most recent completed order date and how many days ago that was, relative to the most recent order date in the whole dataset.
WITH details AS (SELECT order_id, customer_id, order_date,
		ROW_NUMBER() OVER(PARTITION BY customer_id ORDER BY order_date DESC) AS date_rank,
        LAG(order_date) OVER(PARTITION BY customer_id ORDER BY order_date) AS prev_order_date
FROM orders
WHERE order_status = 'Completed')
SELECT order_id, d.customer_id, customer_name, order_date, prev_order_date, timestampdiff(day, prev_order_date, order_date) as days_since_last_order
FROM details d 
JOIN customers c ON c.customer_id = d.customer_id
WHERE date_rank = 1
ORDER BY days_since_last_order DESC;

WITH completed_order AS (SELECT order_id, customer_id, order_date AS completed_date,
		ROW_NUMBER() OVER(PARTITION BY customer_id ORDER BY order_date DESC) AS completed_date_rank
FROM orders
WHERE order_status = 'Completed')
SELECT co.order_id, co.customer_id, customer_name, completed_date, timestampdiff(day, completed_date, (SELECT MAX(order_date) FROM orders)) as days_since_last_order
FROM completed_order co 
JOIN customers c ON c.customer_id = co.customer_id
WHERE completed_date_rank = 1
ORDER BY days_since_last_order DESC;

-- Q7) For every order, find that customer's very next order and how many days later it happened
WITH T AS (SELECT order_id, customer_id, order_date,
		LEAD(order_date) OVER(PARTITION BY customer_id ORDER BY order_date) as next_order_date,
        LEAD(order_id) OVER(PARTITION BY customer_id ORDER BY order_date) as next_order_id
FROM orders)
SELECT order_id, customer_id, order_date, next_order_date, next_order_id, TIMESTAMPDIFF(day, order_date, next_order_date) AS days_to_new_order
FROM T;

-- Q8) Customer Spending Tier
WITH details AS (SELECT customer_id, ROUND(SUM(quantity * unit_price * (100 - discount_pct) / 100 ), 2) as total_spent
FROM order_items oi 
JOIN orders o ON o.order_id = oi.order_id
GROUP BY customer_id)
SELECT c.customer_id, customer_name, total_spent, 
		CASE WHEN total_spent >= 100000 THEN "Platinum Tier"
			 WHEN total_spent >= 70000 THEN "Gold Tier"
             WHEN total_spent >= 30000 THEN "Silver Tier"
             WHEN total_spent > 0 THEN "Bronze Tier"
             ELSE "No Purchase"
		END AS Customer_tier
FROM customers c 
LEFT JOIN details d ON c.customer_id = d.customer_id
ORDER BY c.customer_id;

-- Q9) cohort retention
CREATE VIEW cohort_retention AS
WITH first_order AS (SELECT customer_id, 
						MIN(DATE_FORMAT(order_date, '%Y-%m-01')) AS cohort_month
                        FROM orders
                        WHERE order_status = 'Completed'
                        GROUP BY customer_id),
	 customer_months AS (SELECT DISTINCT customer_id, DATE_FORMAT(order_date, '%Y-%m-01') AS order_month
							FROM orders	
                            WHERE order_status = 'Completed'),
	 cohort_activity AS (SELECT f.customer_id, cohort_month, order_month,
							TIMESTAMPDIFF(MONTH, cohort_month, order_month) AS month_number
                            FROM first_order f
                            JOIN customer_months c ON c.customer_id = f.customer_id),
	 cohort_size AS (SELECT cohort_month, COUNT(DISTINCT customer_id) as cohort_customers
						FROM first_order
                        GROUP BY cohort_month)
SELECT ca.cohort_month, cohort_customers, COUNT(DISTINCT ca.customer_id) AS active_customers,
		month_number, ROUND(COUNT(DISTINCT ca.customer_id) * 100 / cohort_customers, 2) AS retention_pct
FROM cohort_activity ca
JOIN cohort_size cs ON cs.cohort_month = ca.cohort_month
GROUP BY ca.cohort_month, month_number;

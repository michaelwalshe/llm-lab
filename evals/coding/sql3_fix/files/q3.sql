SELECT c.country,
       ROUND(AVG(oi.qty * oi.unit_price), 2) AS avg_order_value,
       COUNT(o.id) AS orders
FROM orders o
JOIN customers c ON c.id = o.customer_id
JOIN order_items oi ON oi.order_id = o.id
WHERE o.status = 'completed'
GROUP BY c.country
ORDER BY avg_order_value DESC;

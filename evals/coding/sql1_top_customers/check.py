import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "_shared"))
from sqlcheck import check

REF = """
SELECT c.name AS customer_name, COUNT(DISTINCT o.id) AS order_count,
       ROUND(SUM(oi.qty * oi.unit_price), 2) AS revenue
FROM customers c JOIN orders o ON o.customer_id = c.id JOIN order_items oi ON oi.order_id = o.id
WHERE o.status = 'completed' AND o.order_date >= '2025-01-01' AND o.order_date < '2026-01-01'
GROUP BY c.id ORDER BY revenue DESC LIMIT 5
"""
check(sys.argv[1], "q1.sql", REF, 0.011)

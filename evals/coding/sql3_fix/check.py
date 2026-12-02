import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "_shared"))
from sqlcheck import check

REF = """
SELECT c.country, ROUND(AVG(t.total), 2) AS avg_order_value, COUNT(*) AS orders
FROM (SELECT o.id, o.customer_id, SUM(oi.qty * oi.unit_price) AS total
      FROM orders o JOIN order_items oi ON oi.order_id = o.id
      WHERE o.status = 'completed' GROUP BY o.id) t
JOIN customers c ON c.id = t.customer_id
GROUP BY c.country ORDER BY avg_order_value DESC
"""
check(sys.argv[1], "q3.sql", REF, 0.011)

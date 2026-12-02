import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "_shared"))
from sqlcheck import check

REF = """
WITH m AS (
  SELECT p.category, substr(o.order_date, 1, 7) AS month, SUM(oi.qty * oi.unit_price) AS rev
  FROM orders o JOIN order_items oi ON oi.order_id = o.id JOIN products p ON p.id = oi.product_id
  WHERE o.status = 'completed' AND o.order_date >= '2025-01-01' AND o.order_date < '2026-01-01'
  GROUP BY p.category, month)
SELECT category, month, ROUND(rev, 2) AS revenue,
       ROUND(100.0 * (rev - LAG(rev) OVER w) / LAG(rev) OVER w, 1) AS pct_change
FROM m WINDOW w AS (PARTITION BY category ORDER BY month)
ORDER BY category, month
"""
check(sys.argv[1], "q2.sql", REF, 0.11)

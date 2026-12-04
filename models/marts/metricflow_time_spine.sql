-- One row per day. The semantic layer joins metrics to this table to fill in days with no orders.
select cast(range as date) as date_day
from range(date '2026-01-01', date '2027-01-01', interval 1 day)

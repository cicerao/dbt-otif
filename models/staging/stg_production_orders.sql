select
    production_order_id,
    order_id || '-' || line_no as order_line_id,
    finished_date
from {{ ref('raw_production_orders') }}

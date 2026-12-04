select
    order_id,
    line_no,
    order_id || '-' || line_no as order_line_id,
    product_id,
    quantity_ordered
from {{ ref('raw_order_lines') }}

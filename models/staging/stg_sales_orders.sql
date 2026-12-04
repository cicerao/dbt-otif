select
    order_id,
    customer_id,
    order_date,
    promised_date
from {{ ref('raw_sales_orders') }}

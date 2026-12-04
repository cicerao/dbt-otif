select customer_id, customer_name, customer_group, state, region
from {{ ref('raw_customers') }}

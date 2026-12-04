-- Customer, with the hierarchy people group by: region > state, and customer group > customer.
select customer_id, customer_name, customer_group, state, region
from {{ ref('stg_customers') }}

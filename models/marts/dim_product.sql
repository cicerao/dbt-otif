-- Product, with the hierarchy people group by: product family > subproduct > item.
select product_id, product_name, product_family, subproduct
from {{ ref('stg_products') }}

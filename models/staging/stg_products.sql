select product_id, product_name, product_family, subproduct
from {{ ref('raw_products') }}

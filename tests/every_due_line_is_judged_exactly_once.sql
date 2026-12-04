-- Lines due in the source and lines in the mart have to be the same set.
select 'due lines' as what, count(*) as n
from {{ ref('raw_order_lines') }} as l
join {{ ref('raw_sales_orders') }} as o on o.order_id = l.order_id
where o.promised_date <= cast('{{ var("as_of_date") }}' as date)
having count(*) <> (select count(*) from {{ ref('fct_order_line_otif') }})

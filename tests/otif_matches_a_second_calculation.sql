-- The mart computes completion with a running total. This test gets to the same
-- verdict another way, straight from the seeds: a line is on time in full when
-- the authorized quantity invoiced on or before the promised date already
-- covers the order. If the two disagree on any line, the build fails.

with second_opinion as (

    select
        l.order_id || '-' || l.line_no as order_line_id,
        coalesce(sum(case when i.status = 'authorized' and i.invoice_date <= o.promised_date
                          then i.quantity_invoiced end), 0) >= l.quantity_ordered as is_otif
    from {{ ref('raw_order_lines') }} as l
    join {{ ref('raw_sales_orders') }} as o on o.order_id = l.order_id
    left join {{ ref('raw_invoice_lines') }} as i on i.order_id = l.order_id and i.line_no = l.line_no
    where o.promised_date <= cast('{{ var("as_of_date") }}' as date)
    group by l.order_id, l.line_no, l.quantity_ordered

)

select coalesce(f.order_line_id, s.order_line_id) as order_line_id, f.is_otif as mart, s.is_otif as second_opinion
from {{ ref('fct_order_line_otif') }} as f
full outer join second_opinion as s on s.order_line_id = f.order_line_id
where f.is_otif is distinct from s.is_otif

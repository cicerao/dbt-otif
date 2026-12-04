-- For each order line: how much was invoiced, and on which day the ordered quantity was reached.
--
-- An order can be delivered in parts. It is complete on the date of the invoice
-- that takes the running total to the ordered quantity, not on the date of the
-- first invoice and not on the date of the last one.

with invoiced as (

    select
        i.order_line_id,
        i.invoice_date,
        i.quantity_invoiced,
        sum(i.quantity_invoiced) over (
            partition by i.order_line_id
            order by i.invoice_date, i.invoice_id
            rows between unbounded preceding and current row
        ) as running_quantity
    from {{ ref('stg_invoice_lines') }} as i
    where i.is_authorized
      and i.invoice_date <= cast('{{ var("as_of_date") }}' as date)

)

select
    l.order_line_id,
    coalesce(sum(i.quantity_invoiced), 0)                                            as quantity_invoiced,
    min(i.invoice_date)                                                              as first_invoice_date,
    min(case when i.running_quantity >= l.quantity_ordered then i.invoice_date end)  as completed_date
from {{ ref('stg_order_lines') }} as l
left join invoiced as i on i.order_line_id = l.order_line_id
group by l.order_line_id

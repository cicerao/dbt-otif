-- One row per order line that is due, with the on time in full verdict and the reason when it failed.
-- The rule is written in models/marts/otif.md and this query follows it line by line.

with lines as (

    select
        l.order_line_id,
        l.order_id,
        l.line_no,
        o.customer_id,
        l.product_id,
        o.order_date,
        o.promised_date,
        l.quantity_ordered,
        c.quantity_invoiced,
        c.first_invoice_date,
        c.completed_date,
        p.finished_date as production_finished_date
    from {{ ref('stg_order_lines') }} as l
    join {{ ref('stg_sales_orders') }} as o on o.order_id = l.order_id
    join {{ ref('int_order_line_completion') }} as c on c.order_line_id = l.order_line_id
    left join {{ ref('stg_production_orders') }} as p on p.order_line_id = l.order_line_id
    where o.promised_date <= cast('{{ var("as_of_date") }}' as date)

),

judged as (

    select
        *,
        completed_date is not null                                            as is_in_full,
        first_invoice_date is not null and first_invoice_date <= promised_date as is_on_time,
        completed_date is not null and completed_date <= promised_date         as is_otif
    from lines

)

select
    order_line_id,
    order_id,
    line_no,
    customer_id,
    product_id,
    order_date,
    promised_date,
    quantity_ordered,
    quantity_invoiced,
    first_invoice_date,
    completed_date,
    production_finished_date,
    is_on_time,
    is_in_full,
    is_otif,
    case
        when is_otif then 'on time in full'
        when production_finished_date > promised_date then 'production finished late'
        when completed_date is null and first_invoice_date is null then 'nothing invoiced'
        when completed_date is null then 'delivered short'
        when first_invoice_date <= promised_date then 'completed late after a partial delivery'
        else 'dispatched late'
    end as otif_reason,
    case when completed_date > promised_date then completed_date - promised_date end as days_late
from judged

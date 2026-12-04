-- Only invoices the tax authority authorized count as delivered. A cancelled invoice never left the plant.
select
    invoice_id,
    invoice_date,
    order_id || '-' || line_no as order_line_id,
    quantity_invoiced,
    status = 'authorized' as is_authorized
from {{ ref('raw_invoice_lines') }}

{% docs otif_rule %}

**On time in full, as this project defines it.** The definition has an owner, the logistics manager, and it changes here first.

1. The unit is the order line. An order with three lines is judged three times.
2. A line is **in full** when authorized invoices add up to at least the ordered quantity. Cancelled invoices do not count.
3. A line is delivered in parts when it takes more than one invoice. It is complete on the date of the invoice that takes the running total to the ordered quantity.
4. A line is **on time** when its first authorized invoice is dated on or before the promised date.
5. A line is **on time in full** when it is complete on or before the promised date. A line that started on time and was completed late is not on time in full.
6. A line promised after the day the numbers are read is not due yet. It is left out of the rate. It is neither a success nor a failure.
7. A line that is due and has nothing invoiced counts as a failure.
8. The **OTIF rate** is lines on time in full divided by lines due.

{% enddocs %}

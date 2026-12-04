# On time in full, in dbt

[![ci](https://github.com/cicerao/dbt-otif/actions/workflows/ci.yml/badge.svg)](https://github.com/cicerao/dbt-otif/actions/workflows/ci.yml)

A small, working dbt project that takes one metric from raw order and invoice tables to a governed definition: on time in full, the share of order lines delivered complete by the promised date.

The data is synthetic and the project runs on a local DuckDB file, so it needs no account and no warehouse. I built and ran this metric in production for a packaging operation that dispatched more than 3,000 orders a day, on dbt with a semantic layer. That project is private. This one shows the same way of modeling in a size you can read in ten minutes.

## Why this metric

On time in full sounds like one number. In practice every word is a decision.

- On time against which date: the date the customer asked for, or the date we promised?
- A customer ordered 1,000 boxes and received 400 on Monday and 600 on Friday. Was that order on time?
- An invoice was issued and cancelled an hour later. Did anything ship?
- An order is promised for next week. Does it count against today's number?

Sales, logistics, and production each have a reasonable answer, and the answers differ. Three teams then bring three rates to the same meeting. The fix is to write the rule down once, give it an owner, and make every report ask the same model.

## The rule

This is the rule of this sample. A real company argues its own, and the point is where it is written. It lives in [`models/marts/otif.md`](models/marts/otif.md) and appears in the generated documentation next to the table. In short:

1. The unit is the order line.
2. A line is in full when authorized invoices add up to at least the ordered quantity. Cancelled invoices do not count.
3. A line delivered in parts is complete on the date of the invoice that reaches the ordered quantity.
4. A line is on time in full when it is complete on or before the promised date.
5. A line that is not due yet is left out of the rate.
6. A line that is due with nothing invoiced is a failure.

## Run it

```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
export DBT_PROFILES_DIR=.

dbt build        # 6 seeds, 11 models, 34 data tests, 4 unit tests
```

Then ask for the metric by name, the way a dashboard or an assistant would:

```bash
mf query --metrics otif_rate,on_time_rate,in_full_rate --group-by customer__region
```

```
customer__region      otif_rate    on_time_rate    in_full_rate
------------------  -----------  --------------  --------------
southeast              0.599222        0.715953        0.906615
midwest                0.559677        0.680645        0.920968
south                  0.572552        0.687063        0.903846
```

Nine in ten lines arrive in full and seven in ten start on time. Fewer than six in ten do both. That gap is why the combined metric exists, and why the reason column matters:

| Reason | Lines |
|---|---|
| on time in full | 1,156 |
| production finished late | 404 |
| dispatched late | 208 |
| delivered short | 129 |
| completed late after a partial delivery | 121 |
| nothing invoiced | 3 |

The largest loss is upstream of logistics. A rate alone would have sent the meeting to the wrong department.

## How it is built

```mermaid
flowchart LR
    seeds[(Raw: orders, lines,<br/>production, invoices)] --> stg[Staging<br/>names and types]
    stg --> int[int_order_line_completion<br/>running total per line]
    int --> fct[fct_order_line_otif<br/>verdict and reason]
    stg --> dims[dim_customer, dim_product]
    fct --> sem[Semantic model<br/>otif_rate, on_time_rate, in_full_rate]
    dims --> sem
```

| Path | What it does |
|---|---|
| `seeds/` | Synthetic source tables, and `scripts/generate_seeds.py` that writes them |
| `models/staging/` | One view per source: names, types, and the rule that only authorized invoices deliver |
| `models/intermediate/int_order_line_completion.sql` | The running total per order line and the date it reached the ordered quantity |
| `models/marts/fct_order_line_otif.sql` | One row per due line: on time, in full, both, and the reason when it failed |
| `models/marts/_marts.yml` | Model contracts, data tests, and unit tests |
| `models/marts/_semantic.yml` | The semantic model and the metrics |
| `models/marts/otif.md` | The written rule |
| `tests/` | Two checks across models, including a second calculation of the verdict |

## Decisions I would defend in a review

**The rule is a document with an owner.** The SQL follows `otif.md` point by point. When logistics and sales disagree, the argument is about a sentence in that file, and the change starts there.

**Completion is a running total.** The date of the first invoice flatters the number and the date of the last one punishes over delivery. The line is complete on the invoice that takes the total to the ordered quantity, which takes a window function and one unit test with two partial invoices.

**Unit tests for the rule, data tests for the data.** The four unit tests feed hand written rows to the models: a partial delivery, a cancelled invoice, a short delivery, a line that started on time and finished late. They run with no data at all, so they fail on a wrong rule and never on a bad load.

**A second calculation.** `tests/otif_matches_a_second_calculation.sql` reaches the verdict another way, straight from the seeds, with no running total. If the two disagree on a single line, the build fails. A test that reuses the model's own logic would agree with the model's own mistakes.

**Contracts on the marts.** The three tables people query have enforced contracts. A column that changes type or disappears fails the build before a dashboard finds out.

**The failure has a reason.** A rate tells you that there is a problem. `otif_reason` tells you whose it is, and the order of the cases in that column is itself a decision: production being late is checked before dispatch being late.

**The metric is defined once, outside the dashboard.** `otif_rate` is a ratio of two measures in the semantic model. Any tool that asks for it by name gets the same numerator, the same denominator, and the same exclusions.

## What I would add for production

- Sources instead of seeds, with freshness checks, and incremental models for the invoice history.
- Slim CI: build and test only what a pull request changed, deferring the rest to production.
- The promised date as a slowly changing value, because promises are renegotiated and the metric has to say against which promise it judged.
- Exposures for the dashboards that read these tables, so a change shows who it reaches.
- On Snowflake or Databricks only `profiles.yml` changes, plus a few type names in the contracts.

## How this was built

I built it with Claude Code, the way I work every day: I write the rule and the review points, Claude Code writes much of the SQL and tests with me, and I read every line before it is committed.

## License

MIT

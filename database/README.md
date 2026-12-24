# TheWallet database

PostgreSQL 18. All amounts are in MAD.

## Run

1. Create a database named `thewallet`.
2. Run `schema.sql` (it deletes and recreates the tables).
3. Run `data.sql` once.

## Tables

| Table | Holds | Relationships |
|---|---|---|
| `users` | Accounts | Owns all personal data |
| `categories` | Shared income and expense categories | Used by entries, budgets and reports |
| `recurring_items` | Salary, rent, subscriptions | Many per user |
| `transactions` | Dated income and expenses | Many per user; may come from a recurring item |
| `budgets` | Monthly limit per expense category | One per user and category |
| `monthly_reports` | Totals of a month | One per user and month |
| `report_category_totals` | Totals by category | Many per report |
| `report_advice` | Advice sentences, in order | Many per report |

## Rationale

**Keys.** Each main table has a generated `id`. The two report detail tables use composite keys, because a row only exists as part of a report.

**Integrity rules enforced by the database**

- One account per email.
- Amounts are positive and stored as `NUMERIC(12,2)`, never as floating point.
- The type of an entry must match the type of its category (composite foreign key).
- Budgets exist only for expense categories.
- A recurring item is recorded at most once per month, and only for its own user.
- One budget per user and category, one report per user and month.

**Deleting.** Deleting a user deletes their data. A recurring item that already has transactions cannot be deleted; it is deactivated instead (`active = false`), so history is kept.

**Normalisation.** The tables are in third normal form, with two deliberate exceptions:

- `type` is repeated in `transactions` and `recurring_items`. The composite foreign key keeps it consistent, and queries stay simple.
- `monthly_reports` stores totals that could be computed. They are a snapshot, so a past report does not change when old entries are edited.

**Mapping to the class diagram.** `Transaction.date` is the column `tx_date`, and `MonthlyReport.month` is `report_month` (first day of the month). `MonthlyReport.advice` is the table `report_advice`.

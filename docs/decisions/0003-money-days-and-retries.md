# 3. Money, days and retries

## Context

Three small choices decide whether the numbers in an expense app can be trusted: how an amount is stored, what "today" means after a flight, and what happens when a request is sent twice.

## Decision

- An amount is a whole number of minor units. `Double` cannot hold every decimal amount, and the error grows when amounts are added up.
- The date of an expense is a calendar day, written as `2026-12-22`. A timestamp would move an expense to another day when the phone changes its time zone.
- The app creates the id of an expense and saves it with `PUT /expenses/:id`. When an answer is lost and the user tries again, the server replaces the same expense instead of adding a second one.
- `DELETE /expenses/:id` hides the expense and keeps its row. Saving the same expense again brings it back in its old place, so undo needs no request of its own.
- `Expense` can only be created with valid values. The form and the server use the same initializer, so they agree on what is valid. Only the form stops a date in the future, because the server does not know which day it is for the user.

## Consequences

- The app shows one currency, the Vietnamese đồng. Another currency needs a currency code beside the amount.
- The time of day is not kept. Expenses of the same day are listed by when the server first received them.
- A deleted expense stays in the database. A public release needs a job that removes old ones for good.
- An id belongs to the user who created it. The same id sent by another user is a different expense.

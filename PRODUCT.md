# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

One Flutter codebase for Android and iOS that respects each OS: Material 3 on Android, HIG on iOS. The current UI uses Material 3 on both.

## Users

Two partners who run the household budget as equals. Each records their own spending on their own phone during the day, and both rely on the same shared picture of the family's money. Neither is "the admin" of the budget.

## Product Purpose

Family Budget lets a family keep its accounts and record income, expenses and transfers in one shared place. It succeeds when both partners keep it up to date and can trust that they see the same, current state.

## Positioning

A shared family space from the start: accounts, categories and transactions belong to the family, and a partner joins with an invite code. It is not a personal expense tracker with sharing added on.

## Operating Context

- Main moment of use: a quick entry on the phone during the day.
- A signed-in user must create or join a family before reaching the main app, and can switch between families.
- The app depends on a separate backend API and has a dedicated screen for when family data is unavailable.

## Capabilities and Constraints

Working today:

- Sign-in with email/password and Google; Sign in with Apple is also supported.
- Family roles: `owner` and `member`.
- Multiple accounts, each with its own currency (UAH, USD and others) and balance.
- Two-level category tree with icons and colors.
- Expenses, income and transfers between accounts. The account screen offers editing only for the last transaction in its list.
- Home shows the family accounts and the five latest family transactions with their author. The "+" button opens a new expense.
- In-app subscriptions for premium access.
- Light and dark themes that follow the system setting. A theme controller exists in code but is not connected to the app.

Not built yet:

- Budget and analytics, goals and planning, and the academy (financial literacy) are placeholder tabs.
- There is no settings screen.

Constraints:

- User-facing text is Ukrainian first; English is the second language. Most UI strings are currently hardcoded in Ukrainian.
- Balances in different currencies must not be presented as one total unless a conversion exists.

Undecided:

- What premium includes compared with free use.
- Whether owners and members should see different things beyond the existing role.

## Brand Commitments

- Name: Family Budget.
- No confirmed logo rules, voice or other identity commitments.

## Evidence on Hand

- Screenshots of the current app: `docs/1.png` (sign in), `docs/2.png` (home), `docs/3.png` (transactions), `docs/4.png` (family selection). They contain test data.
- No testimonials, user numbers, reviews or research. Do not invent them.

## Product Principles

1. Shared by default: make it clear that the data belongs to the family, not to one person.
2. Partners are equal: do not design one as the manager and the other as a helper.
3. Recording comes first: frequent daily entry matters more than rare setup.
4. Money must be unambiguous: amount, currency, account and transaction type are always clear.
5. Be honest about state: never present unfinished features or unavailable data as working.

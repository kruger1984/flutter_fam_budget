---
name: Family Budget
description: A shared wallet for two partners, with the money up front
colors:
  wallet-teal: "#006A60"
  wallet-teal-dark: "#005048"
  fresh-mint: "#9EF2E4"
  mint-dark: "#82D5C8"
  on-money: "#FFFFFF"
  canvas: "#F4FBF8"
  canvas-dark: "#0E1513"
  ink: "#161D1C"
  ink-dark: "#DDE4E1"
  ink-soft: "#3F4947"
  ink-soft-dark: "#BEC9C6"
  bar: "#E9EFED"
  bar-dark: "#1A2120"
  transfer: "#CCE8E2"
  transfer-dark: "#334B47"
  no-category: "#DDE4E1"
  no-category-dark: "#303635"
  cash: "#FFB300"
  card: "#FF7043"
  bank: "#42A5F5"
  member-violet: "#8E4EC6"
  member-orange: "#E8590C"
  member-blue: "#1C7ED6"
  member-pink: "#D6336C"
  error: "#BA1A1A"
typography:
  balance:
    fontFamily: "Roboto"
    fontSize: "22px"
    fontWeight: 600
    lineHeight: 1.27
    letterSpacing: "0px"
    fontFeature: "tnum"
  title:
    fontFamily: "Roboto"
    fontSize: "22px"
    fontWeight: 400
    lineHeight: 1.27
    letterSpacing: "0px"
  section:
    fontFamily: "Roboto"
    fontSize: "16px"
    fontWeight: 500
    lineHeight: 1.5
    letterSpacing: "0.15px"
  body:
    fontFamily: "Roboto"
    fontSize: "16px"
    fontWeight: 400
    lineHeight: 1.5
    letterSpacing: "0.5px"
  amount:
    fontFamily: "Roboto"
    fontSize: "16px"
    fontWeight: 600
    lineHeight: 1.5
    letterSpacing: "0.5px"
    fontFeature: "tnum"
  detail:
    fontFamily: "Roboto"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.43
    letterSpacing: "0.25px"
  label:
    fontFamily: "Roboto"
    fontSize: "14px"
    fontWeight: 500
    lineHeight: 1.43
    letterSpacing: "0.1px"
rounded:
  surface: "12px"
  fab: "16px"
  sheet: "20px"
  full: "9999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
components:
  money-block:
    backgroundColor: "{colors.wallet-teal}"
    textColor: "{colors.on-money}"
    rounded: "{rounded.surface}"
    padding: "4px 0px"
  money-block-dark:
    backgroundColor: "{colors.wallet-teal-dark}"
    textColor: "{colors.on-money}"
  amount-row:
    textColor: "{colors.ink}"
    typography: "{typography.body}"
    rounded: "{rounded.surface}"
    padding: "8px 16px"
  tone-badge:
    rounded: "{rounded.full}"
    size: "40px"
  fab:
    backgroundColor: "{colors.fresh-mint}"
    textColor: "{colors.wallet-teal-dark}"
    rounded: "{rounded.fab}"
    size: "56px"
  fab-dark:
    backgroundColor: "{colors.mint-dark}"
    textColor: "#003731"
  button-filled:
    backgroundColor: "{colors.wallet-teal}"
    textColor: "{colors.on-money}"
    typography: "{typography.label}"
    rounded: "{rounded.full}"
    height: "40px"
  navigation-bar:
    backgroundColor: "{colors.bar}"
    height: "80px"
---

# Design System: Family Budget

## Overview

**Creative North Star: "The Shared Wallet"**

Open the wallet and the money is right there. One deep teal block holds the balances, and everything around it is quiet enough to read at a glance. The screen is dense and practical: it answers "how much is there" and "what changed" before anything else, and it never makes the user hunt for a number.

The wallet belongs to two people, so it shows whose hand was in it. Each partner has a name color, each category keeps the icon and color the family chose, and a new record is briefly tinted in the color of the person who added it. Color is warm and present, but it always says something.

The system is Material 3 on both platforms, seeded from teal, with a small set of roles of its own. It rejects two looks: the cold bank (grey-blue formality, small dense tables, a dry tone) and the crypto exchange (neon, dark gradients, charts for the sake of charts). The home screen is the reference implementation. Older screens may still use raw `Colors.*` values; bring them to this system when they are reworked.

**Key Characteristics:**

- One saturated teal block per screen, reserved for the family's money
- Pastel round badges on the left, tabular amounts on the right
- Every accent color stands for a category, an account type or a person
- Flat surfaces, grouped by proximity instead of stacked cards
- Motion that shows money moving, and nothing else

## Colors

A deep teal wallet on a barely green canvas, with warm pastel badges as the only other color. Light and dark themes are both designed: names ending in `-dark` are the dark theme values.

### Primary

- **Wallet Teal** (#006A60, dark theme #005048): the money block, filled buttons and, in the light theme, income amounts. It is `moneySurface` in `lib/shared/themes/app_colors.dart`.
- **Fresh Mint** (#9EF2E4, dark theme #82D5C8): the "+" button. On the money block, #9EF2E4 is the secondary text color in both themes. In the dark theme #82D5C8 is also the income color.

### Secondary

- **Cash Yellow** (#FFB300), **Card Coral** (#FF7043), **Bank Blue** (#42A5F5): account types. These are seeds: a badge shows the pale tone with a dark icon of the same hue.

### Tertiary

- **Member Violet** (#8E4EC6), **Member Orange** (#E8590C), **Member Blue** (#1C7ED6), **Member Pink** (#D6336C): seeds for the names of family members, assigned by sorted user id so that both phones agree. The text uses the same hue at 37% lightness in the light theme and 80% in the dark one.

### Neutral

- **Canvas** (#F4FBF8 / #0E1513): the screen background.
- **Ink** (#161D1C / #DDE4E1): names, amounts and headings.
- **Soft Ink** (#3F4947 / #BEC9C6): details, day labels and time.
- **Bar** (#E9EFED / #1A2120): the navigation bar.
- **Transfer** (#CCE8E2 / #334B47): the badge of a transfer.
- **No Category** (#DDE4E1 / #303635): the badge of a record without a category color.
- **Error** (#BA1A1A): destructive actions and failures.

### Named Rules

**The One Wallet Rule.** A screen has at most one large saturated surface, and it holds money. If a second block wants teal, it is not the most important thing on the screen.

**The Meaning Rule.** Every accent color stands for a category, an account type, a person or an action. If you cannot say what a color means, remove it.

**The Tone Rule.** A color picked by a user or sent by the server never goes on the screen as it is. Pass it through `toneOf()`, which keeps the hue and guarantees at least 4.5:1 between the icon and the badge.

## Typography

**Body Font:** Roboto, the Material default

One family in a few sizes. Hierarchy comes from the weight and size of the numbers, not from large headings.

### Hierarchy

- **Balance** (600, 22px, 1.27): account balances on the money block, the strongest text on the screen.
- **Title** (400, 22px, 1.27): the app bar and the heading of an empty state.
- **Section** (500, 16px, 1.5): section headings, deliberately quieter than the balances.
- **Body** (400, 16px, 1.5): account and category names, on one line with an ellipsis.
- **Amount** (600, 16px, 1.5): transaction amounts.
- **Detail** (400, 14px, 1.43): account type, account name and time. A member name inside it is 500.
- **Label** (500, 14px, 1.43): day labels and button text.

### Named Rules

**The Aligned Digits Rule.** Every amount uses tabular figures and weight 600, and comes from `toMoney()`: Ukrainian grouping, the currency symbol and a real minus sign (−).

**The Text Role Rule.** Take styles from `Theme.of(context).textTheme`. A hard-coded font size breaks the scale and the system font setting.

## Layout

The screen margin is 16px and the content inside a block is inset by another 16px, so headings, badges and day labels share one left edge and all amounts share one right edge. Row text starts 68px from the edge of its block: 16px of padding, a 40px badge and a 12px gap.

Spacing uses a 4px base: 4, 8, 12, 16 and 24px. Rows have 8px above and below, a new day starts after 16px, a new section after 24px. Scrollable content ends with 96px of free space so that the "+" button never covers the last row for good.

Content is one column up to 600px wide, centered on wider screens. From 840px the accounts and the transactions stand side by side with a 24px gap, up to 1080px in total.

### Named Rules

**The Room for a Name Rule.** An amount stays on the right only while the name keeps room for about a dozen letters. Otherwise it moves under the name. The decision is measured from the real text, not from the screen size or the font scale alone.

## Elevation & Depth

The interface is flat. Depth comes from color: the teal block stands out from the canvas because it is dark, not because it floats. Only the default Material shadows remain: a faint one under the money block (elevation 1) and a clear one under the "+" button (elevation 6). Transactions lie directly on the canvas without a card.

## Shapes

Corners are gently rounded: 12px for the money block and for the ripple and tint of a row, 16px for the "+" button, 20px for the top corners of bottom sheets. Badges are full circles and filled buttons are pills. There are no borders or dividers: rows are separated by space.

## Components

### Buttons

- **Primary action:** the 56px mint "+" button, centered above the navigation bar. It records an expense, or adds the first account when there are none. There is one per screen.
- **Filled button:** a teal pill with white text for the single action of an empty or error state.
- **Text button:** for quiet actions such as "Повторити" and "Усі рахунки (9)". Its label lines up with the text column above it, and the target is at least 48px high.
- **States:** Material ripple, focus and disabled states are kept as they are.

### Cards / Containers

- **Money block (signature):** the only card. Wallet Teal, 12px corners, white names and balances, mint details. It shows four accounts and collapses the rest behind "Усі рахунки (N)" when there are six or more.
- **Loading:** the same teal block with white shapes at 20% opacity in place of the badges and text.

### Amount Row (signature)

The row behind every account and transaction (`AmountRow`): a badge, a name, one line of details and an amount with an optional time under it. Use it for any new list of money.

### Tone Badge (signature)

A 40px circle with an icon at 55% of its size (`ToneBadge`), 56px in an empty state. Account types and transfers use Material icons, categories use the Heroicons that the family has picked.

### Navigation

The Material 3 navigation bar with four labelled destinations: outlined icons, filled when selected. The app bar shows the family name in the center.

### Motion

Motion shows what happened to the money. A changed balance counts to its new value in 600ms. A new record slides into the list in about 360ms, keeps a 16% tint of its author's color and fades out by the end of the second second. Expanding a list takes 200ms. Everything uses ease-out curves, and nothing moves on the first load. With system animations turned off, the values and rows appear at once and only the tint remains.

## Do's and Don'ts

### Do:

- **Do** put the family's money on the one Wallet Teal block (#006A60, dark theme #005048).
- **Do** take colors from `ColorScheme` and `lib/shared/themes/app_colors.dart`, and check both themes.
- **Do** build lists of money from `AmountRow` and `ToneBadge`.
- **Do** back every color with text, an icon or a sign: "+" and "−" for income and expense, a written name for a person.
- **Do** keep touch targets at 48px or more and test at 360px wide with a font scale of 1.3 and 2.0.
- **Do** respect the system setting that turns animations off.

### Don't:

- **Don't** look like a cold bank: no grey-blue formality, small dense tables or dry tone.
- **Don't** look like a crypto exchange: no neon, dark gradients or charts for the sake of charts.
- **Don't** use `Colors.red`, `Colors.green`, `Colors.blue` or hex values inside a screen.
- **Don't** wrap every row in its own card or separate rows with dividers.
- **Don't** add balances in different currencies into one total.
- **Don't** animate anything that has not changed.

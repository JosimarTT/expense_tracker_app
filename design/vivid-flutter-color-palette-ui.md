# Llamita Design System

## 1. Authority and scope

This document is the source of truth for new views and shared UI components.
It defines typography, exact colors, color roles, spacing, shapes, interaction
states, responsive behavior, and validation expectations.

The baseline is the soft pastel palette and bundled artwork, locally bundled
Nunito, and the approved profile-creation refinements. This document does not
authorize a layout redesign of existing views or a change to business behavior.

Priority when references conflict:

1. Explicitly approved product/design changes, incorporated into this document.
2. The normative rules and component recipes in this document.
3. Screen mockups for composition and details not yet specified here.
4. Flutter Material defaults only for properties not specified here.

Older Stitch exports and HTML are references, not competing specifications.
Do not copy their alternate hex values, fonts, shadows, or obsolete preview cards.
All measurements below are Flutter logical pixels; type sizes respect the user's
text scaling. Hex values are opaque RGB unless an opacity is explicitly stated.

Implementation locations:

- [Palettes](../lib/app/theme/app_palette.dart)
- [Shared colors and semantic extension](../lib/app/theme/app_colors.dart)
- [Light/dark themes and shared component defaults](../lib/app/theme/app_theme.dart)
- [Profile form](../lib/features/profiles/presentation/profile_dialog.dart)
- [Currency components](../lib/features/profiles/presentation/currency_widgets.dart)
- [Category artwork tile](../lib/features/profiles/presentation/category_avatar.dart)
- [Artwork](../assets/images/)


## 2. Design principles

- Warm, friendly, local-first: white cards on dimmed light surfaces, and dimmed dark
  surfaces, with a slight tint: blue in Sky, golden in Honey, green in Sage. Only
  transaction and due-entry rows take their category's color (3.6).
- Clear hierarchy: strong headings and values, restrained supporting text.
- Soft geometry without making every control a pill.
- One dominant primary action per view or modal.
- Use color with text, icons, borders, or selection indicators, never alone.
- Keep offline/privacy copy accurate. Do not advertise unimplemented features.
- Reuse shared components before introducing a new visual variant.

### 2.1 Voice and mascot

The app is a friendly helper, not a best friend. The llama carries the warmth; the
words stay short and plain. It reports how the user is doing and never judges how
they spend.

- State the fact first, then add a little warmth.
- Use "you" and everyday words. No slang, pet names or baby talk.
- Keep exclamation marks for greetings and real wins.
- No guilt or lectures.
- Errors, deletions, backups and restores stay plain, without mascot humor.

Planned mascot moments, not yet implemented. Each needs its own artwork and an
approved design before it is built, in the same hat and outline as the current
llama.

| Moment | Llama | Example text |
|---|---|---|
| Savings goal reached | Celebrating | "Goal reached. Nicely done!" |
| Close to the budget | Slightly worried | "You've used 85% of this month's budget." |
| Over budget | Surprised or sheepish, never panicking | "You're 40 over budget this month." |

Show a moment when the state changes, not on every visit, inside the related card
or a dismissible banner, never in a blocking popup.

## 3. Exact color tokens

The tokens in 3.1 mirror `AppPalette` and change with the chosen palette; all
others mirror `AppColors` and are shared by every palette. In Flutter, prepend `FF`
for the opaque alpha channel: `#FDC46A` becomes `Color(0xFFFDC46A)`.
Do not invent nearby colors, apply arbitrary opacity, or derive new palettes
from a seed for roles already specified here.

### 3.1 Palette and accent colors

Sky is the default palette. White cards, text, category and semantic colors never
change with the palette. The `dark` tokens apply in dark mode only.
Keep palette backgrounds dimmed and grayish, never vivid: they must stay visibly
different from the expense, income and savings containers, which sit directly on them.

| Token | Sky | Honey | Sage | Role |
|---|---|---|---|---|
| primary | #9CC7EC | #FDC46A | #A8CF9E | Main actions, active choices, selection badges; text on it is textHeadline |
| primaryLight | #D5E4F5 | #FAE6BF | #D5E6C9 | Primary container, selected chips, progress track |
| primarySubtle | #F0F5FB | #FDF6E8 | #F0F7EA | Light selected-avatar background; notice fill, 70% opacity over modal surface |
| primaryDark | #2F5F8C | #80520F | #3F6B38 | Selected-avatar and floating labels in light mode |
| progress | #437AAC | #A66C17 | #4F7D44 | Light-mode progress bars, spinners and focused input border; notice lock icon |
| noticeBorder | #C0DCF3 | #FCE2AE | #CFE5C8 | Notice outline, 70% opacity over modal surface |
| scaffoldBg | #F0F5FB | #FBF6EB | #EEF5E7 | Main background |
| surfaceWarm | #EDF3FA | #FAF3E6 | #ECF3E4 | Input fills, chips, and secondary containers |
| borderLight | #DEE5F0 | #F0E6D4 | #D9E6CF | Card outlines, dividers, unselected choices |
| borderInput | #CBD6E5 | #E4D7BE | #C5D7BA | Resting input and currency-selector border |
| darkScaffoldBg | #15191D | #1B1914 | #171B16 | Main background |
| darkSurface | #1F252B | #27241C | #20261F | Cards, modals, unselected avatar cards |
| darkSurfaceWarm | #2A323A | #343027 | #2C332A | Inputs, chips, selected avatars, semantic containers |
| darkBorder | #37414A | #433E32 | #384136 | Component borders and dividers |
| darkChipSelected | #2F4C66 | #584826 | #3A5235 | Selected chip and tonal action fill |

Shared accents:

| Token | Hex | Role |
|---|---|---|
| coral | #B8433F | Expense/error accent and amounts |
| coralLight | #FEECE8 | Light expense/error container |
| coralForeground | #A03A37 | Expense summary foreground on coralLight |
| mint | #2F7A4D | Income/success accent and valid-name indicator |
| mintLight | #E0EFD5 | Light income/success container |
| mintForeground | #24653E | Income summary foreground on mintLight |
| sky | #3A6EA5 | Information and savings accent |
| skyLight | #D9E9F5 | Light information container |
| skyForeground | #2C5F93 | Savings summary foreground on skyLight |
| lavender | #B590F8 | Decorative accent |
| lavenderLight | #F4EEFF | Matching decorative tint |

### 3.2 Shared light surfaces and text

| Token | Hex | Role |
|---|---|---|
| cardSurface | #FFFFFF | Cards and elevated surfaces |
| modalSurface | #FFFFFF | Dialogs and bottom sheets |
| textHeadline | #332923 | Headings, prominent values, text on primary |
| textBody | #4A3E36 | Body text, actionable labels, icon outlines, artwork facial details |
| textMuted | #766B64 | Supporting copy and secondary labels |
| textPlaceholder | #8A7F77 | Hints only; never entered values |
| chartOther | #9E9188 | The donut's grouped "Other" segment in light mode |

### 3.3 Shared dark text and accents

| Token | Hex | Role |
|---|---|---|
| darkTextPrimary | #FAF4EE | Primary text |
| darkTextMuted | #A89E96 | Supporting text and hints |
| darkExpense | #FBAD98 | Expense/error accent |
| darkIncome | #B1D7BF | Income/success accent |
| darkInfo | #A0BEDF | Information and savings accent |

### 3.4 Reserved avatar/category backgrounds

| Token | Hex |
|---|---|
| avatarNekoBg | #FFF1DF |
| avatarPiggyBg | #FFEAE7 |
| avatarKumaBg | #F7ECE1 |
| avatarBobaBg | #EFE9FC |

These remain available for avatar/category artwork. Do not apply individual
backgrounds to the profile-creation avatar cards: those use one shared surface.

### 3.5 Component-specific colors

The currency badge is neutral (7.2); the notice uses the palette tokens in 3.1.
White foregrounds are `#FFFFFF`; transparent surface tint is intentional.

### 3.6 Category colors

Users choose from these twelve, in `CategoryOptions.colors`. Stone is
the default for new and unknown categories.

| Name | Hex | Name | Hex |
|---|---|---|---|
| stone | #BDBAB6 | coral | #F79C8C |
| blue | #93B7E0 | rose | #EBA9C4 |
| teal | #8CCFCB | periwinkle | #8F93DC |
| green | #A3D3A8 | olive | #C5CC7E |
| lavender | #CFB3E6 | butter | #F8DC8C |
| apricot | #F9BE85 | sand | #CDAE92 |

These color the tiles, charts, filters and row tints. The drawings have their own, stronger colors (3.7).

Row tint: transaction rows, Home's due-entry rows, the active categories in
Manage categories, the Due and Upcoming cards of the Schedules page and the tiles
of the category grid (7.5) are filled
with the category color mixed into the card surface, 30% in light and 16% in dark
mode (`CategoryAvatar.rowTint`), without an outline. Weaker light tints vanish into
`scaffoldBg`. On this fill use `onSurface` or the body text color, also for icon
buttons, the `on...Container` colors for amounts, and `onExpenseContainer` for
error text: muted text and the plain accents fall below 4.5:1. Disabled icons keep
the Material disabled color. No other card or list is tinted by category.

### 3.7 Category artwork colors

Only for the SVGs in `assets/images/categories`, never for widgets. They do not
follow the category's color or the palette.

The outline is #4A3E36.

| Fill | Hex | Fill | Hex |
|---|---|---|---|
| coral | #F47C68 | sand | #C8996B |
| blue | #6FA3E0 | lavender | #BC90E3 |
| green | #7CC686 | rose | #EC85B0 |
| butter | #FACF57 | teal | #5FC2BC |
| honey | #FFB23E | sky | #B5DCF5 |
| apricot | #F9A352 | cream | #FFF6EA |
| pink | #FDC9BD | | |

White details stay #FFFFFF.

## 4. Color usage and theme mapping

| Semantic role | Light | Dark |
|---|---|---|
| Scaffold | scaffoldBg | darkScaffoldBg |
| Card/modal surface | cardSurface / modalSurface | darkSurface |
| Warm container/input | surfaceWarm | darkSurfaceWarm |
| Primary text / `onSurface` | textHeadline | darkTextPrimary |
| Body text | textBody | darkTextPrimary |
| Secondary text / `onSurfaceVariant` | textMuted | darkTextMuted |
| Hint text | textPlaceholder | darkTextMuted |
| Standard component border | borderLight | darkBorder |
| Input border | borderInput | darkBorder |
| Focus border | progress | primary |
| Primary / onPrimary | primary / textHeadline | primary / textHeadline |
| Progress bar / track | progress / primaryLight | primary / darkBorder |
| Expense/error, income, information accents | coral, mint, sky | darkExpense, darkIncome, darkInfo |
| Primary container | primaryLight | darkSurfaceWarm |
| Income container | mintLight | darkSurfaceWarm |
| onIncomeContainer | mintForeground | darkIncome |
| Expense/error container | coralLight | darkSurfaceWarm |
| onExpenseContainer | coralForeground | darkExpense |
| Information container | skyLight | darkSurfaceWarm |

Dark mode uses pastel accents; text and icons on them are textHeadline. Use `AppSemanticColors` for these foreground/container pairs. Error
messages must include explicit text, not merely a coral border.

Prefer `Theme.of(context).colorScheme` and `textTheme` for normal widgets.
Use direct `AppColors` references and the `AppPalette` extension only for explicitly
defined component recipes.
Do not assume accent/container pairs meet text-contrast requirements; see section 10.
Do not apply opacity to normal text to create hierarchy: use its named text role.

## 5. Typography

### 5.1 Font and scale

Use locally bundled **Nunito** for all application text. Do not fetch fonts at
runtime or mix in Quicksand/Plus Jakarta Sans from the exported HTML.

| Role | Flutter basis | Size | Weight | Usage |
|---|---|---|---|---|
| Page headline | headlineMedium | 24 | 800 | Welcome/page headline, prominent totals |
| Modal/page title | titleLarge | 20 | 700 | Dialog/sheet title |
| Section/item title | titleMedium | 16 | 700 | Card title, currency code |
| Main body | bodyLarge | 15 | 600 | Main prose, entered values |
| Supporting body | bodyMedium | 13 | 500 | Subtitle, helper copy, notice |
| Form section label | titleMedium override | 13 | 700 | Profile form labels; tracking 0.5 |
| Primary button | button text style | 16 | 700 | Main action label |
| Avatar label | button text override | 12 | 700 | Llama/Neko/Piggy/Kuma/Boba |
| Currency badge symbol | titleMedium override | 24 | 700 | Symbol within the 48px badge |
| Quick-currency label | chip label | 14 | 700 | Symbol and ISO code |

Form section labels use uppercase in the profile form. Body copy and buttons use
sentence case. Preserve currency codes and user-entered capitalization.
The 14px chip size is the explicit target for new implementations; its current
implementation still inherits its size from Material.

Use primary/body colors for content the user must read or act on. Reserve muted
colors for supporting hierarchy, not every paragraph. Avoid light font weights.
Retain the base Nunito/Material line-height and letter-spacing defaults except
the explicit form-label tracking above; no custom global line-height is approved.
Unlisted Material text roles are not additional design tokens.

### 5.2 Scaling and content

- Respect system text scaling; do not clamp the whole app to preserve a mockup.
- Allow headings, error messages, supporting copy, and menu entries to wrap.
- Truncate only compact identity displays, with a full-name tooltip.
- Never shrink normal text with `FittedBox` to fit a layout. The decorative
  currency symbol may scale down within its bounded badge.
- Use locale-aware money formatting and symbols; pair ambiguous symbols with ISO codes.

## 6. Spacing, shapes, borders, and elevation

### 6.1 Spacing vocabulary

| Value | Use |
|---|---|
| 4 | Icon/text micro-gap, title/subtitle |
| 6 | External profile-name label to input; badge inner padding |
| 8 | Standard label/control gap, quick-currency gap, avatar-card gap |
| 10 | Notice icon/text gap; avatar vertical padding |
| 14 | Notice padding |
| 16 | Standard card padding and section gap; dashboard gutter; profile modal top padding |
| 20 | Major profile section gap; currency picker padding |
| 24 | Profile modal horizontal/bottom padding; page gutter baseline |
| 32 | Large composition separation when needed |

Use these values rather than arbitrary per-view increments. Page compositions may
adapt gutters to available width, but must not compress controls below usability.

### 6.1.1 Card spacing convention

Standardize visible content insets, not identical padding properties on
components with different intrinsic spacing:

| Card composition | Internal spacing |
|---|---|
| Standard content: summaries, charts, statistics, budgets | 16px on all sides |
| ListTile / SwitchListTile rows | 16px horizontal content padding; no added vertical content padding; preserve intrinsic vertical spacing |
| Illustrated empty states | 24px on all sides |

- Dashboard cards and section headers share a 16px page gutter, within the
  existing centered maximum-width layout. Do not add implicit horizontal card
  margins inside that gutter.
- Section titles and their actions sit above the cards, never inside one, and
  cards are never nested. `SectionHeader` insets the title 4px at the sides and
  pads it 12px above and below: add 12px above it, so 24px separates it from the
  card before, and nothing below, so 12px separates it from its own card. The
  action keeps its 48px touch target.
- A trailing icon button uses 4px right padding, so that its icon lines up
  with the month selector's chevron (swipe hint, Monthly budget title). Card
  content keeps the 16px inset.
- Related transaction rows have 8px separation. Standard dashboard cards have
  16px separation; distinct sections, each with its own title, use 24px. The Home summary is one group
  with 12px gaps: Expenses spans the full width with a `headlineMedium`
  amount; Income and Savings share the row below with `titleLarge` amounts.
  When the month has income, Expenses adds an "N% of income" badge at the right
  of the label row, below the label when both do not fit: bold `bodyMedium` in
  the expense accent on a `surface` fill, 12px corners, 8px by 4px padding.
  8px under the amount follows an 8px bar with 4px corners: expense accent on a
  `surface` track, full from 100% while the badge keeps the real percentage.
  All three use 16px padding, a 24px icon and a `titleMedium` label (no
  FittedBox). Income and Savings have equal height side by side, and stack when a label or
  amount does not fit on one line in half the width. Savings uses `skyForeground` (#2C5F93,
  5.8:1) on `skyLight`, and `darkInfo` on the dark warm surface; it has no
  sign prefix. Savings adds the all-time "X left" (`bodyLarge`) under the amount;
  it counts toward the width that stacks the two cards. Expenses keeps the
  whole month's spending. When some of it was paid from savings, the badge and bar cover the part paid
  from income, and one wrapping line "From income X · From savings Y"
  (`bodyLarge`) sits 8px under the bar. Without income, omit the badge and the
  bar.
- Prefer zero card margins and explicit parent gaps. Transaction cards retain
  their explicit 8px bottom margin to separate rows.
- Preserve the 24px card radius, flat surfaces, touch targets, and text scaling.
  Do not set fixed card heights or compact density to force identical heights.
- Component-specific exceptions must be documented here or in their recipe,
  not introduced as arbitrary per-view padding.

Dashboard adoption is verified here; unrelated existing screens are not
implicitly restyled by this convention.

### 6.2 Shape and size recipes

| Component | Corner radius | Size/border |
|---|---|---|
| Card | 24 | Flat, no border |
| Dialog | 24 | Flat, standard border 1 |
| Snackbar | 24 | Floating and flat; 16 side inset, 8 bottom |
| Dropdown and action menu | 20 | Default menu surface and elevation |
| Bottom sheet | 32 at top | Drag handle when draggable; form sheets have none |
| Input/currency selector/date field | 20 | Input resting border 1.2 light / 1 dark; focus 2 |
| Month and date-range control | 20 | Surface fill, input resting border, 48 high like the profile selector |
| General filled/elevated action | 16 | Minimum height 54 |
| Profile Create button | 16 | Minimum height 56; full available form width |
| Text/outlined action | 16 | Minimum 48 x 48 |
| Tonal action | 16 | 40 high; `primaryContainer` fill, `darkChipSelected` in dark mode; `onPrimaryContainer` text |
| Avatar card | 16 | Minimum height 76; unselected border 1, selected 2 |
| Currency badge | 16 | 48 x 48; padding 6; border 1 |
| Quick-currency chip | 12 | Padding horizontal 8 / vertical 4; border 1 or selected 1.5 |
| Security notice | 18 | Padding 14; border 1 |
| Selection badge (`SelectionBadge`) | Circle | Diameter 20; primary fill, textHeadline check icon 12 |
| Category tile | 30% of its width | 40 x 40 by default; artwork 75% of the tile |

Flat surfaces are the default: zero card, app-bar, and chip elevation and no
surface tint. Do not add shadows to quick-currency chips. Every action button has
16px corners, set by the theme without per-button overrides; only filter chips are
stadium pills.
The tonal action is for a secondary action that must stand out without competing
with the primary one; no screen uses it now. Set its colors with
`FilledButton.styleFrom`: `FilledButton.tonal` takes `secondaryContainer`, which
is the expense tint here.
Default Material hover/pressed/focus feedback is retained unless specified;
`primaryDark` is reserved for an explicit pressed-color override, not an
instruction that all current buttons already implement one.

## 7. Component recipes and states

### 7.1 Profile creation

- Below 600px viewport width use a bottom sheet; at 600px and above use a dialog.
- Form max width 520; available height capped at 90% after keyboard/safe areas.
- Scroll content; preserve horizontal padding and keyboard access to actions.
- Five equally sized avatar cards span the row, with 8px gaps. Llama comes first
  and is preselected for a new profile. Labels stay on one line, scaled down only
  when they do not fit.
- All unselected cards share surfaceWarm in light mode / darkSurface in dark.
- Selected cards use primarySubtle / darkSurfaceWarm, primary border, and the
  selection badge (6.2) anchored to the full card's top-right corner.
- The 20px badge overlaps the corner by 5px, so its center sits 5px inside the
  card's top and right edges. Reserve enough gutter space; the badge must not
  collide with its neighbor or clip.
- Unselected avatar labels use secondary text; selected labels use primaryDark
  in light mode and darkTextPrimary in dark mode.
- Name label is external; the input contains a person icon and example hint,
  with no duplicate floating label.
- Show the selection badge (6.2) at the end of the name input, with a semantic label,
  only for a nonblank name available among loaded profiles.
  Duplicate checks trim names and compare case-insensitively in this form.
  This is UI validation, not a database-wide uniqueness guarantee.
- Do not include the removed live profile-preview card.
- Currency is immutable once a profile is created. Do not imply a change action.
- Cancel/close preserves the active profile. The form has no restore action; the
  welcome screen offers "Restore backup" as an outlined button below "Create your
  first profile".
- Editing reuses this form with the title "Edit profile", a "Save" button and
  only the avatar and name; it shows no currency section or notice.

### 7.2 Currency selector and symbol badge

- Selector row: warm fill, input border, 20px radius; show symbol, ISO code,
  currency name, a formatted example, and the search affordance.
- Every formatted example is `12,345` plus the currency's decimals, written as
  the device region writes it.
- Symbol badge, in both modes: `surface` fill, `outlineVariant` border and
  `onSurface` symbol. It carries no accent color, so it suits every palette.
- The badge is decorative; the selector's textual code/name carries its meaning.
- Currency picker dialog: max width 480 and 85% of available height; padding 20.
- Picker rows show the ISO code and currency name on two lines, with no
  formatted example.
- Picker rows center the badge, text and check vertically. The selected row
  has a trailing check and its own fill: `primaryContainer` in light mode, and
  in dark mode 20% `primary` blended over the unselected row color.
- Search matches supported names/codes/countries. Show explicit no-results text,
  result counts, and a clear-search affordance. Cancellation preserves selection.

### 7.3 Quick-currency chips

- USD, EUR, JPY, GBP, BRL in one horizontally scrollable row; do not wrap.
- Include a locale-aware symbol and ISO code; selection adds a trailing check.
- Selected: primary fill/border, textHeadline text/symbol/check, border width 1.5.
- Unselected: warm surface, standard border width 1, body text, muted symbol.
- Use weight 700, radius 12, zero resting and pressed elevation.
- Preserve selected semantics, keyboard interaction, and currency-name tooltips.
- These are selectable controls styled as compact badges, not passive labels.

### 7.4 Currency notice

- Light: primarySubtle fill and noticeBorder outline at 70% opacity.
- Dark: darkSurfaceWarm fill and darkBorder outline.
- Both: opaque progress lock icon, size 18; 10px text gap.
- Text uses supporting body size but primary text color for readability.
- Say only that the currency cannot be changed later; do not present it as a
  failure. The welcome screen says where data is saved.
- Do not reuse coral/error styling for this informational notice.

### 7.5 Shared form, loading, and error behavior

- Open every form with `showAdaptiveForm`: a bottom sheet below 600px viewport
  width, a dialog otherwise. Tapping outside or dragging never closes it.
  Forms other than profile creation use `AdaptiveForm`: a scrolling title and
  fields, with the actions pinned below. On short screens or with large text the
  actions scroll with the fields. Form sheets cannot be dragged, so they show no
  drag handle and keep a fixed 24px padding above the title. Stacked fields have
  12px between them. Entered values use `bodyLarge` in every field, dropdowns
  included. Confirmations stay dialogs. The transaction form's sheet always takes
  all the height it may use, so changing the type does not resize it.
- Profile, category and schedule names stop at 30 characters as they are typed
  or pasted, with no counter or message.
- Dropdown menu: use `AppDropdown` for a short list, and a searchable picker
  (like the currency picker) for a long one. The menu opens in 100ms (instantly
  with reduced motion), just below the field and at its width; near the bottom of
  the screen it moves up to fit. It has 20px corners and no padding above the
  first row or below the last, so their fill follows the corners. The selected row has a
  trailing check and the picker's selected fill, across the full menu width:
  `primaryContainer` in light mode, 20% `primary` over the menu surface in dark
  mode. Long entries wrap; the closed field stays on one line and shows no check.
  Action menus have the same corners and no selection mark.
- Dropdown icons show in the menu and in the closed field. Transaction types use
  the Home cards' icons in their `onIncomeContainer`, `onExpenseContainer` and
  `onInfoContainer` colors (`TransactionTypeIcon`). Categories use their 32px
  artwork tile, profiles their avatar. Other options have no icon.
- Category grid (`CategoryGrid`), in the transaction form only: a "Category"
  `labelLarge` label, 4px, then every offered category at once, by name. A tile has
  the 32px artwork tile on the left and the name beside it in `bodyMedium`, in the
  body text color, centered vertically. It has 6px padding with 12px after the
  name, a 6px icon gap, 16px corners, a minimum height of 48 and the category's
  row tint (3.6). The selected tile keeps its tint and adds a 2px `primary` border
  and the selection badge (6.2), which overlaps the top-right corner by 5px as on
  avatar cards (7.1). Selecting moves no content. Tiles flow into rows with 8px
  gaps, so the badge touches no neighbor, as many to a row as fit with their whole
  names. The tiles of every row but the last share its spare width equally. A name
  wraps only when its tile would be wider than the row; there is no ellipsis. The
  tiles sit in a window like the category form's icon window (12px padding, 20px
  corners, the input resting border, an always-visible scrollbar) that is as high
  as its rows, up to 184px (three rows), and opens scrolled to the selection. A long press shows the full name. Tapping a tile closes the keyboard.
- The transaction form chooses its type with a switch (`TransactionTypeSwitch`, a
  Material `SegmentedButton`), the first field, at the form's width: Income,
  Expense and Savings in `bodyLarge`, without the types that have no active
  category. The selected segment has the picker's selected fill, with no check or
  icon. It has 16px corners, the input
  resting border and a minimum height of 48. Segments stack when a label does not
  fit beside the others. Tapping one closes the keyboard. The schedule and category
  forms keep their type dropdowns.
- The category form shows Color, then Icon. Icons are grouped by theme under
  `bodyMedium` titles, in the chosen color, inside a window that scrolls on its
  own so the fields stay in view. The window takes the height left under the
  "Icon" label (`AdaptiveForm.fill`), at least 112px. It has 12px padding, 20px
  corners, the input resting border and an always-visible scrollbar. The form
  itself scrolls only when the fields and that minimum do not fit, as with the
  keyboard open, large text or a short screen. A save error shows above the
  "Icon" label.
- Pick dates with `DateField`: an input with a label, the date and a calendar
  icon, tappable as a whole. An optional date has a clear button. Do not use a
  text button for a date.
- Choose between modes whose effects need explaining with radio rows: the circle
  leading, no side padding, and under each title what it would do. The first is
  preselected.
- Management lists (categories, schedules) are pages opened from Settings, never
  dialogs: app bar, 16px gutter, 760px maximum width, content in cards, and the
  add button pinned at the bottom. Manage categories has one card per category,
  8px apart: active ones tinted (3.6), archived ones on the plain card surface.
- Confirm actions that remove data with `confirmDelete`: an error-colored filled
  button (`error` / `onError`). Reversible actions such as archiving keep the
  primary button. A deletion that offers Undo asks nothing.
- Undo message: after swiping a transaction away, a snackbar says "Transaction
  deleted." with an Undo action for 6 seconds, or until dismissed with a screen
  reader. Only the latest deletion can be undone; restoring a backup drops it.
- Every snackbar floats with the recipe in 6.2 and keeps the inverse surface
  colors, set by the theme without per-message overrides. Dashboard snackbars sit
  above the bottom bar, which stays usable.
- Every delete icon is `Icons.delete_outline_rounded`, including the swipe
  background.
- Show notices and empty messages without artwork in a `MessageCard` (standard
  card, muted icon, 12px gap), not as loose text on the page background.
- Validate required values inline, preserve input on failure, and reveal the field
  with the error when it is outside the viewport.
- While saving, disable repeat submission and controls; show saving text.
  Block close/back/barrier dismissal during a pending save.
- Show storage and validation failures explicitly and provide a valid retry path.
  Use `errorMessage` for the reason; never show exception types or SQL errors.
- Loading, empty, content, and error are separate states; never show empty success
  content when a storage operation has failed.
- Inputs retain named resting, focus, error, and focused-error borders.
- For unspecified disabled/hover/pressed states use shared Material theme
  behavior, not ad hoc opacity changes in individual views.

### 7.6 Home, Transactions, and Stats composition

The approved [look-and-feel reference](./references/look_and_feel.jpg) defines the
composition of these three views and the soft pastel mood. Its sample amounts,
exact colors, and fonts do not replace this document's tokens or imply seeded
user data.

- Bottom navigation: Home, Transactions, central Add action, Stats, Settings
  (a gear), with 28px bundled icons. The selected tab has a primary-filled icon and a bold
  label; keep the selected semantics. There is no container highlight. When any
  label is wider than its slot, hide all four and show icons only, with a
  long-press tooltip and unchanged semantics. Never shrink, truncate or break a
  label mid-word.
- Home: a single profile-selector/month-controls header without a separate
  greeting/avatar row; settings remain accessible through the Settings tab.
  Home's closed profile selector shows only the name; its menu and tooltip, and
  the Settings tab's selector, show the name with the currency code.
  Retain screen titles on Transactions, Stats, and Settings. Settings shows only its
  title and the profile selector, without month controls.
  Follow with the expense/income/savings summary cards (savings target and
  progress live in Stats), spending overview
  with category donut and legend, then the three latest transactions and View all.
  The Recent transactions header has no total-count badge.
  On Home and Transactions each transaction has its own card, with zero margins
  and explicit 8px gaps; no card encloses the list. Home's "Recent transactions"
  title and View all sit above the cards.
  Home and Transactions end after their content without a generic motivational
  footer. Retain actionable empty-state guidance.
  Do not show a separate remaining-to-allocate card or budget action on Home.
- Home due entries: a section between the summary cards and the spending overview,
  shown only when schedules of the selected profile wait for confirmation,
  whatever month is viewed. The header shows "Due entries (N)", where N is the
  number of schedules with something due, and View all, which opens the Schedules
  page. List at most three, oldest due date first, one card each, 8px apart, laid
  out and tinted (3.6) as Home's Recent transactions: category tile and name, and on the right the
  signed amount in its transaction color above "Due <date>", with the year only
  when it is not the current one. Both move below the name under the same
  conditions as in transaction rows. A row has no button: tapping the card opens
  the Confirm entry form with the amount prefilled and Cancel, Skip entry and Post
  entry actions, and screen readers hear that it confirms the entry. Names and
  amounts wrap and are never truncated. A loading failure shows a retry action. Automatic entries that fail keep their banner.
- Confirm or skip all: offered when at least two planned entries are due,
  counting every missed date. On Home it is a full-width text button below the
  due rows, with no extra gap, covering every due schedule, listed or not. On the
  Schedules page it is a text button at the end of the "Due" heading, below it
  when both do not fit, with 4px above the pair. Both open a "Due entries" form:
  a note that entries post with their scheduled amounts and dates and that
  skips cannot be undone, then one checkbox row per schedule, oldest first, all
  ticked, the box leading. A row shows the name, "Due <date>" or "N entries
  since <date>", and the signed total in its transaction color, at the right
  under the same conditions as in transaction rows. Actions are Cancel, "Skip N"
  and "Post N", where N counts the entries in ticked rows; both are disabled at
  zero. A row whose category is archived starts unticked, says "Category
  archived. It can only be skipped." and disables Post while ticked. It is all
  or nothing: a failure changes nothing and shows the reason in the form.
- Home savings uses actual savings transactions, not income minus expenses,
  scoped to the selected profile and month. Show the saved amount in the
  summary row with the all-time savings left under it (omitted until loaded), and
  hide it with the summary when totals exceed the supported range. Savings left
  may be negative.
- Spending from savings: the transaction form shows a "Paid from savings" switch
  under Category, for expenses only, with "Savings left: X" as its subtitle once
  loaded. Changing the type drops the choice. Marked rows add a "Paid from
  savings" line. Expense totals, category charts, trends and the comparison
  include this spending. The Stats summary adds a "Paid from savings" row under
  Expenses when above zero, and no savings-left line.
- Settings: five sections, each a `SectionHeader` title above one standard card
  of divided rows, spaced as in 6.1.1. Every row has a leading icon; rows that open
  a page or form also have a chevron.
  - "Profile": Edit profile, Create profile and the automatic savings switch.
  - "Manage": Manage categories and Scheduled transactions.
  - "App", for choices that apply to all profiles: the "Due reminders" switch,
    the appearance rows and the "Language" dropdown. The switch reads "At 9:00 on the day a planned transaction
    is due. Applies to all profiles." and shows as off while the phone blocks
    notifications; refusing permission leaves it off with a snackbar pointing to
    the phone's settings.
  - "Backup": Back up data and Restore backup.
  - "Spreadsheet": Export transactions and Import transactions.

  Backup and Spreadsheet rows have no chevron but a short, plain explanation that
  says "Saving…", "Restoring…", "Exporting…" or "Importing…" while it runs; all
  four rows are disabled meanwhile. Export transactions saves every transaction of the selected
  profile as CSV, newest first, and shows "Exported N transactions.", or "No
  transactions to export." without opening a dialog. Delete profile follows as an
  error-colored outlined button.
- Import transactions picks a CSV file, then opens an "Import transactions" form:
  the file's transaction count and the profile, "Add" and "Replace" radio rows
  with their counts, then notes on new categories, rows without an ID and skipped
  unused money, each only when it applies. When the file leaves the order of day
  and month open, a "Date order" dropdown above the rows shows one of its dates
  read both ways, preselected from the device's region. "Import" is disabled when
  the chosen mode changes nothing. Replace needs a further `confirmDelete`
  confirmation with the counts and a "Replace" button. A file that cannot be read
  shows no form, only the reason.
- Restoring from the Settings tab opens a "Restore backup" form with the backup's
  date and one checkbox row per profile in it, all ticked, the box leading. Each
  row says whether it replaces a profile on this device, with both transaction
  counts, or adds one, noting a shared name. "Restore" is disabled with nothing
  ticked. Replacing needs a further `confirmDelete` confirmation with a "Replace"
  button naming the profiles. Afterwards the app shows Home. The welcome screen
  restores everything without asking. A damaged profile stays in the list with a
  disabled, unticked box and "Damaged, cannot be restored". The welcome screen
  restores the others and names the skipped ones in the confirmation message.
- Appearance rows in Settings: a "Dark mode" switch and a "Color palette" row. The switch
  always shows what is in use. The app follows the device until the switch is first
  changed, then keeps that choice; no row returns to following it. The palette row
  has the title and, at the right of the same line, one 36px circle per palette in
  that palette's primary color, a textHeadline check on the selected one, and 48px
  touch targets with a tooltip and semantic label. The selected name is not written
  out. When the circles do not fit, they move below the title. These choices apply
  to all profiles.
- Language: an `AppDropdown` with a leading globe icon, labeled "Language", in
  the "App" section of Settings and below the actions on the welcome screen. It
  offers "Phone language" (the default), "English" and "Español"; the two names
  are never translated. A choice applies to the whole app at once.
- Schedules page: Due, Upcoming, Paused and Completed sections with the category
  manager's headings; empty sections are hidden, and each is sorted by next date,
  then name. One card per schedule, 8px apart: tinted under Due and Upcoming (3.6),
  plain under Paused and Completed. It shows the category tile, centered vertically,
  then the name, signed amount in its `on...Container` color, recurrence ("Every
  week", with "· Automatic" when it posts itself), "Due" or "Next" date and "Until"
  end date, aligned in one column. The actions menu (Skip entry, Edit, Pause or Resume,
  Cancel schedule in the error color) sits at the top right with 4px right
  padding, level with the name. A due planned entry has a filled primary
  "Confirm" button, its only button, at the end of the date line; it moves below the date
  when both do not fit.
- Stats budget: a "Monthly budget" section title above one standard card. A
  budget in use, also one set in an earlier month, has edit and delete icon buttons beside
  the title, with tooltips, delete in the error color. Without a budget the card explains it and shows a full-width
  "Set monthly budget" button.
- Stats budget rows: Needs, Wants, Savings, in that order, 16px apart inside that card, share one recipe: the bucket name and whole percentage, written
  "Needs · 55%", in `bodyLarge`, with a bold status on
  the right; 8px; an 8px rounded progress bar; 8px; the detail line. When the
  title and status do not fit on one row, the status wraps below. Needs, Wants
  and custom buckets show "left" or "over" as status, "spent of limit" as
  "X of Y" detail, a primary bar, and an error bar when over budget. In a month
  without income, they omit the status and bar and show only "X spent", under the
  note "Add this month's income to see your limits. You can use a future date."
  Savings shows "to go", "Reached" or "extra", "saved of target" as "X of Y", and an
  onInfoContainer bar. Clamp the bar at completion without hiding excess amounts.
  Keep cents. Without a savings bucket or with a zero savings target, omit the
  status and bar and show the saved amount with the reason: no target in this
  budget, income needed, or a zero target. Do not assume a default 20%
  allocation.
- Summary-card direction arrows sit immediately before the Expenses/Income
  labels in one compact row, with the amount below. Arrows indicate money
  direction, not a comparison or trend, and do not repeat the accessible label.
  Use 24px rounded Material call-made/call-received arrows for stronger visual
  weight without changing the card padding or semantic colors.
- Summary-card label, amount, and arrow share `onIncomeContainer` or
  `onExpenseContainer`. These explicit foregrounds preserve semantic hues and
  provide at least 4.5:1 contrast against their containers in both themes
  (light income 6.22:1, light expense 5.82:1; dark 8.26:1 and 7.14:1).
  Amounts in tinted rows use them too (3.6); amounts on plain cards and forms
  keep the income, expense and info accents.
- Transaction amounts show + for income, - for expenses, and no sign for savings,
  which are set aside rather than earned or spent.
- Dates follow the app's language. English uses month first in the US region and
  day first elsewhere; Spanish uses day first and 24-hour time.
- Add transaction starts on today. When another month is viewed (Home's month, or
  the month scope on Transactions and Stats), it starts on the same day and time
  in that month, limited to its last day. It preselects, per type, the category
  of the entry added last by hand. Edit transaction has a "Duplicate" text button
  between Cancel and Save. It turns the open form into an unsaved Add form dated
  today, replacing an archived category with the first active one.
- Transactions: searchable category/notes/amount, All/Income/Expense/Savings filters,
  newest/oldest sorting, and Today/Yesterday/calendar-date groups. Category is
  the primary label; notes are secondary. Normal transaction rows place the
  amount and date/time in a right-aligned column, with date/time below amount.
  A row with nothing under the category centers it vertically and keeps the
  height of the other rows.
  Home shows Today, Yesterday, or 2–6 days ago when viewing the current month.
  Older and future entries show a localized calendar date (for example Oct 14);
  previous-month views use calendar dates throughout. Include the year for
  entries outside the current year. Transactions shows time under its
  existing date-group headings. The date tooltip exposes the full timestamp.
  Large text and long amounts retain a stacked fallback; generated savings
  retain their read-only explanation. Tap-to-edit remains available on Home
  and Transactions for editable entries; saving requires explicit confirmation.
  Home has no inline delete icons. Transactions has none either: delete is a
  swipe-left gesture (error-container background, delete icon, 24px radius)
  that deletes at once and offers Undo (7.5). Each
  deletable row also exposes a "Delete <title>" semantic action for assistive
  tech. A dismissible info hint ("Swipe left to delete. Tap to edit.") on the
  primary container, with onPrimaryContainer icons and text, shows
  once per session while deletable rows exist. Generated savings cannot be
  edited, swiped or deleted.
- Transactions header: title row with search and filter icon buttons. The
  filter button (tune icon) opens a "Filter & sort" bottom sheet (32px top
  radius, drag handle, max width 560) with a Reset text action, Sort by
  (Newest/Oldest first) and Type stadium pills, and a full-width "Show N
  transactions" button that closes it. The button shows a count badge for
  active sheet choices (type, categories, non-default sort). Choices live in a
  per-profile scope shared with Stats; Home keeps its own month
  picker and its month is carried over only by "View all" and by switching
  from Home to Transactions while the scope is a single month. Type pills (the
  row under the month picker and the sheet's Type section share one widget and
  one value) are single-select; a selected type uses its semantic colors with a
  1px foreground border: Expense expenseContainer/onExpenseContainer, Income
  incomeContainer/onIncomeContainer, Savings infoContainer/onInfoContainer;
  "All" and unselected pills keep the default chip style.
  The Categories section shows every matching category in alphabetically sorted,
  wrapping multi-select stadium pills, with no search box or collapsed subset.
  Selected pills use the category's existing color, black or white text chosen
  for at least 4.5:1 contrast, and a matching checkmark; unselected pills use the
  default chip surface with the category icon in its color. "Select all" selects
  the visible categories; "Clear" removes the category restriction (an empty
  selection means all categories). "Show archived" defaults off and reveals
  archived categories with an "(archived)" suffix, without hiding their
  transactions when no category restriction is active. A selected category that
  has since been archived stays visible while selected.
  Categories of other transaction types are hidden. Changing Type or turning
  off "Show archived" clears only category selections that become hidden.
  The archived visibility preference is retained per profile and reset by Reset;
  it does not count as an active transaction filter.
  Cap the sheet content at 85% of viewport height with 16px content insets;
  its controls scroll vertically while the title/Reset and results button stay
  visible, including at 320px and 2x text scale.
  The sheet's Date
  section has Month, Year and Custom range pills (the range is picked with
  the Material date range picker, ends inclusive); Reset returns to the
  current month. Year opens on the year in view: that of the month, or the one a
  custom range ends in. The month picker then shows the year with previous and
  next year arrows, followed by a close button ("Back to monthly view") at the
  right end that returns to the current month. A custom range replaces the picker with a
  full-width control in the same style with the range and the same close button.
  Lists load 100 rows at a time with an outlined "Load more" button so a long
  period never loads all its rows. Tapping search replaces the title with an inline
  field (back arrow, clear button) so no extra row appears. Search is
  case-insensitive "contains" over category, notes and amount (currency
  symbol and grouping separators ignored; comma or dot accepted as the decimal), run in SQL within the selected month. Below it sits
  only the full-width month picker (no profile selector; switch profiles from
  Home or Settings), then All/Income/Expense/Savings stadium-shaped pills with
  no checkmark that wrap rather than scroll when space is short.
  Transaction rows use 16px horizontal content padding with no additional
  vertical content padding: retain ListTile's intrinsic vertical spacing and
  touch targets rather than adding height around its existing layout.
  Between the month control and the pills, Transactions shows the removable
  filter chips and "Clear" described for Stats below, without the type chip (the
  pills show the type). A type filter alone shows neither.
- Stats shares Transactions' date range, single Type, category selection and
  search (including the inline search field and filter sheet). Its header has
  search and filter actions, the active-filter badge, and the same date/range
  control, without a profile selector. Sort remains a list-only preference.
  Under the date control, each active type, category and search has a removable
  stadium chip (default chip surface; the type icon in its color, the category
  icon or a search icon; a close button), then a "Clear" text button that removes
  them all and keeps the dates and sort. They wrap with 8px gaps. Removing the
  search chip also closes the search field. While a chip shows, "Not affected by
  filters" (bodySmall) heads Monthly budget, Category limits and Savings goals,
  which stay last.
  Home's month is independent; Home's overview/Other shortcut explicitly carries
  its month into Stats.
  Totals, category breakdowns and trend points come from profile-scoped SQL
  aggregates, not the paginated transaction list or an all-history row stream.
  The category donut remains expense-only; Income/Savings filters show their
  filtered summary totals and a truthful empty donut.
  The trend card shows one of expenses, income or savings, or all three, as
  running totals: each point is the sum from the start of the range (the amount
  saved in it, not a balance). The lines end at today's period, or at a later one
  that has an entry; the date axis keeps the whole range. A line of one point
  shows a dot.
  Single-select All, Expense, Income and Savings type pills sit at the top of its
  card, wrapping with 8px gaps; Expense is the start. The choice affects only this
  card, per profile, until the app closes. A shared Type filter decides the card's
  type and hides the pills.
  All draws three 2px lines without fills on one scale, set by the largest total
  of any type: expenses solid, income dashed (8px, 4px gaps), savings dotted (2px,
  4px gaps). One type has a solid line, scaled to its own total. "Running total"
  heads a legend with one row per shown type, 4px apart: a 24px line sample, 8px,
  the type and, at the right, its total, which moves below when it does not fit.
  Three 1px `outlineVariant` gridlines, without labels, mark one third, two thirds
  and the top of the scale. The tooltip lists the date, then each shown type in
  the legend's order as its total so far and, in parentheses, that period's own
  amount ("$700 (+$200)"), with the type name only in All. It stays inside the
  chart beside the touched point, so it does not cover the legend. Trend tooltips
  have an `outlineVariant` border.
  Show a previous-full-calendar-month comparison only in Month mode, using the
  same type/category/search restrictions. Year and Custom range replace the
  comparison with "Expenses in the selected period."
  Write the comparison as "Up 25% vs previous month.", with "Down" for a
  decrease, "<1%" for a smaller change, and "Unchanged vs previous month." for
  equal totals. From 10 times the previous total, write "31x the previous
  month." instead. Both numbers are whole and drop the rest, so they never
  overstate the change.
  Trends are daily for ranges up to 31 days, weekly up to 190 days, monthly
  up to 10 years, and yearly beyond, so Year shows its 12 months.
  Use local-calendar boundaries, zero-filled intermediate periods, localized
  date labels/tooltips, year labels for monthly and yearly ticks, and exact monetary totals.
  Keep the last loaded chart content while a new scope loads, without replacing
  the whole screen with a spinner. Aggregate errors have an explicit retry action.
  A compact "Monthly summary" or "Period summary" section below the analytics
  shows income, expenses,
  savings, and remaining to allocate (income minus expenses not paid from
  savings, minus savings); the heading has no currency code. One standard card
  holds Income, Expenses and Savings rows, 8px apart: the type icon, 8px, the
  label, and the unsigned amount at the right, bold `bodyLarge` in the icon's
  color (`onIncomeContainer`, `onExpenseContainer`, `onInfoContainer`). "Paid
  from savings" has no icon, is indented 32px under Expenses and stays in the
  normal text style. An amount that does not fit beside its label moves below
  it. 12px below, "Remaining to allocate" (`titleMedium`) and its amount
  (`titleLarge`) have their own card: `incomeContainer`/`onIncomeContainer`
  from zero up, `expenseContainer`/`onExpenseContainer` below zero, keeping the
  minus sign. With a type, category or search filter, omit that card and end the
  rows card with the bodySmall note "Clear type, category and search filters to
  see what remains to allocate."; a date range alone keeps the amount.
  Preserve negative remainders and zero-income values; do not substitute an
  ambiguous "used" percentage or progress bar. Budget editing, percentages,
  and bucket progress follow the summary only in Month mode, using the existing
  full-month business rules. Year/custom scopes
  hide targets/editing and show "Budget targets are available in Month view only."
  The budget editor sets whole percentages only; Needs/Wants classification belongs to
  the category and is edited in the category form. When the month uses an earlier budget, show "Using the budget
  from <month>. Changes apply from <this month>." above the percentages. "Delete budget" shows only when a budget
  is in use and asks to confirm, naming the month the budget was set in.
  Budget filtering remains deferred. Hide the summary and show the
  existing explicit error when totals exceed the supported range.
- Stats category limits: a "Category limits" section below Monthly budget, in Month mode only and hidden when no category qualifies.
  Rows are sorted by name and use the
  budget row recipe: category name, bold "left" or "over", primary bar (error
  when over), "X of Y".
- Stats savings goals: a "Savings goals" section, last on Stats, shown in every date view and hidden when no
  active savings category has a goal. It says "All time."
  The title has a "Manage" text button that opens Manage categories at the
  Savings group. Rows are sorted by name, 16px apart, and use the budget row
  recipe: category name, bold "to go", "Reached" or "extra", an onInfoContainer
  bar clamped at completion, and "X of Y". With a target date and the goal not
  reached, one more line 8px below says "Save X a month to reach it by <date>.",
  "Save X by <date>." in the target month, or "Target date <date> has passed." A
  loading failure shows a retry action.
- Category limit note: saving an expense that leaves its category over the limit
  shows a snackbar, "<Category> is <amount> over its monthly limit." No note
  otherwise.
- The category form has an optional "Monthly limit (<currency>)" field under
  Budget classification, for expenses only. For savings only, it has an optional
  "Savings goal (<currency>)" field and a "Target date (optional)" date field
  with a clear button under Transaction type; the picker starts today.
- All views share the selected profile, but Home has its own calendar month.
  Transactions and Stats share their detailed scope. Savings and income
  are excluded from expense charts (the donut and the expense trend). Archived categories remain in history.
- Category charts and legends use each category's own color, matching its icon.
  The trend uses the accent and container of its type: expense, income, or info
  for savings.
  Category legends use three aligned columns: category left, amount right,
  whole-number percentage right, or "<1%" for an amount that rounds to zero.
  Long category names wrap to two lines, then end in an ellipsis; a name with a
  word wider than its column stays on one line with an ellipsis, so no word
  breaks. Tapping the name reveals a tooltip and semantics retain the full name.
  Place the legend below the donut when measured amounts, available width,
  or text scaling make a side-by-side layout too cramped. Never truncate money.
  Independently rounded percentages can sum to 99% or 101%.
  Home uses a compact 112px donut with the legend alongside it at normal text
  sizes. Show all categories when there are five or fewer; otherwise show the
  four largest individual categories and aggregate the rest as Other, always
  last even when its combined amount is larger. Use the same grouping in the
  donut and legend, exact summed minor units, and a neutral textMuted /
  darkTextMuted segment for Other. Its tooltip and semantics identify the
  grouped categories, and tapping opens Stats, which retains the full breakdown.
  Stats repeats neither the period nor the total under "Expenses by category" or
  the trend title: the header and the Total expenses card give them.
  The donut's center is empty, and neither the donut nor its card repeats the
  total: the summary cards give it. Large text or long amounts can still stack
  the legend below the chart. Never shrink text or clip money to force two
  columns. When the widest amount does not fit its column even below the chart,
  stack each legend entry: category and percentage on one line, amount on the
  line below.
  Use exact formatted amounts and named categories in legends; colors alone
  must not carry meaning. Daily-chart semantics list dates and amounts.
- Never invent percentage changes, savings achievements, or chart segments.
  Explicitly show no-data states; omit comparison percentages when the previous
  month's expense total is zero. Compare whole months, not a fictional week.
- Aggregate minor units exactly before converting normalized chart ratios to
  floating point. Surface out-of-range display totals rather than truncating.
- Use existing Nunito type roles, 24px cards, flat surfaces, 12/16/24px spacing,
  semantic income/expense containers, and bundled artwork.
- Welcome screen: a hero card (mascot, "Welcome to Llamita!" and one line),
  three separate feature cards with a one-line description each (spending, saved
  on this device, profiles, in that order), then the two actions. It has no header
  row. The Language dropdown follows the actions.
- Mascot: the llama (`MascotImage`) on the welcome screen at 140px and on the
  dashboard's empty state at 120px, over a circle 86% of its size in the primary
  container. The Stats total card shows the llama saving into a piggy bank
  (`llamita_saving`) at 96px. Both are decorative and excluded from semantics.
- Stats has no encouragement card and no count of recorded expenses.
- Keep the header in the scrollable content so long identities and 2x text
  cannot push content outside a narrow screen. Keep controls reachable at 320px.
- No database, sync, receipt, bank, or monetization changes are implied.

## 8. Layout, icons, and motion

- Use safe areas and available viewport dimensions, not device-name checks.
- Desktop layouts constrain readable form width rather than stretching fields
  across the entire window.
- Preserve scrolling with keyboard insets and large text. No fixed-height text
  containers that overflow at 2x text scale.
- Use Material icons for actions and status. Categories, avatars and bottom-bar
  destinations use the SVGs in `assets/images`.
- The llama mascot, its scenes and the launcher icon are the one exception to the
  SVG artwork rules below: shaded raster images with their own outline and colors,
  the same in every palette. Their sources are in `design/mascot`.
- Artwork has rounded outlines, flat fills, and no gradients, CSS, or
  filters. Bottom-bar icons use a textBody outline. Avatars use a thinner soft brown #8C6A58
  outline, with eyes, mouths and nostrils in textBody, and may shade with flat
  shapes one tone darker than the fill. The bottom-bar outline uses
  `currentColor`, and the selected icons' #FDC46A fill is replaced with the palette's primary. Other artwork keeps its
  colors in every palette.
- Category icons (colors in 3.7): lines 2.4 on a 48 canvas with round ends and
  joins, soft flat fills and no shading.
- Category artwork sits on a tile of the category color mixed 70% into white
  (`CategoryAvatar.tint`), the same everywhere, including tinted rows (3.6), and in
  both themes, so the dark outlines stay visible.
- Reuse existing navigation and modal helpers; do not stack duplicate create forms.
- Keep existing Material route/interaction transitions. Dropdown menus open in
  100ms. Profile validation reveal
  scroll uses 200ms. No new decorative animation or custom motion curve is specified.
- Respect reduced-animation preferences when adding motion in the future.

## 9. Implementation checklist for new views

1. Identify semantic roles and reuse an existing component recipe.
2. Use the exact palette tokens and Nunito type roles; no arbitrary color literals.
3. Implement light and dark states together, including selection/focus/errors.
4. Apply the spacing/shape recipe; document necessary new variants before reuse.
5. Include loading, empty, error, success, and pending-interaction behavior.
6. Verify selection without relying only on color; provide labels and tooltips.
7. Add focused widget tests for layout, states, and any new token mapping.
8. Exercise narrow 320px, standard 390px, and desktop widths, including 2x text.
9. Run relevant tests, analyzer, and an appropriate build without launching the
   app/emulator. Visual verification is performed manually by the user.
10. Update this document when an approved design rule changes.

## 10. Known gaps and proposals (not approved visual changes)

The rules above preserve the current palette; they do not certify accessibility.
Do not silently darken or substitute colors to resolve these issues.

| Gap | Current evidence / impact | Follow-up |
|---|---|---|
| Pale pastel marks | Palette primaries on white and pastel donut slices or swatches are below 3:1 | Keep the legend with names and amounts, and never rely on these fills alone |
| Washed-out supporting text | bodyMedium defaults to muted; avatar labels are also muted | Consider body text color for essential copy, keeping muted only for secondary hierarchy |
| Compact touch targets | Quick chips use compact density and shrink-wrapped hit areas | Review expanded invisible targets of at least 48 x 48 without enlarging the visual pills |
| Partial type-scale enforcement | Shared theme defines five text roles; chips inherit font size; avatar labels inherit button weight | Centralize named styles and explicit sizes in a later code change |
| Inherited Material metrics | Line height, chip label padding, and some state colors remain framework defaults | Add explicit tokens only when a reviewed design requires deterministic metrics |
| No app-wide adoption audit | Older feature views may use local styles outside these recipes | Audit and migrate view by view; this document-only change does not restyle them |

Retained accessibility requirements: meaningful semantics, keyboard access,
non-color-only selection, text scaling, clear validation messages, and visible
loading/error states. Known palette exceptions must remain visible in this list
until resolved through an approved design change.

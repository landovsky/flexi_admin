# Double-click a field to edit — analysis

Task hriste:#436x · 2026-12-18 · status: **built** (branch `feat/dblclick-to-edit-436x`), Tomas test-drives it in siposervis before merging

**Decided (2026-12-18, Tomas: "build it" after the demo):** the recommendations below. Opt-in
`config.dblclick_to_edit` (off by default), mouse/pen only, focus only (no pickers opened), hover hint +
Edit-button tooltip (hover hint = text cursor only: the row tint was dropped after Tomas's test drive), no keyboard shortcut, no double-click without a usable Edit button. #2qc4 merged
first (PR #57, Edit button also at the bottom); its button keeps `click->form#enable` + the edit path,
so the lookup finds either button. Tomas's scope: a double-click opens the *whole* form, the user then
works as usual; the focused field is a convenience.

**Request (Tomas):** on a long form the Edit button can be below the fold. A double-click on a field
should switch the form into edit mode instead. Does that work for every input type?

**Short answer:** yes for every type the gem renders, with one browser catch that decides the design.
Every field in a locked form is `disabled`, and Chrome, Safari and Firefox send **no** `dblclick` (and no `click`, `mousedown`
or `mouseup`) from a disabled control, not even to a parent. All three do send `pointerdown` / `pointerup`.
So the gem has to spot the double-click itself from two `pointerdown`s. It can't just listen for `dblclick`.

## 1. How a locked form becomes editable today

1. Show page: `Resource::ViewComponent` puts the Edit button (pencil) in the sticky header
   (`view_component.html.slim:15`): `data-controller="form"`, `data-action="click->form#enable"`,
   `data-form-resource-path-value=edit_resource_path(resource)`. With `disable_buttons` the button is greyed
   out, and with `hide_buttons: :edit` it isn't rendered at all.
2. `form_controller.js#enable` → `fetchTurboContent` (`utils.js`) does `GET /…/:id/edit` with
   `Accept: text/vnd.turbo-stream.html` and passes the response to `Turbo.renderStreamMessage`.
3. `ResourcesController#edit` → `render_edit_resource_form(disabled: false)` returns
   `turbo_stream.replace(resource.form_id, <FormComponent disabled: false>)`. The **whole form frame is
   replaced** with new DOM. Cancel does the same thing with `fa_form_disabled=true`, and so does a successful save.
4. Locked means `FormComponent#disabled`: `@disabled || !can?(:update)` (CanCan). Each helper then renders
   its control `disabled`. Locked text-like fields also get the copy button (`render_field_wrapper`).

What this means for the feature:
- The double-click can reuse exactly this path. It needs no new server endpoint.
- The node that was double-clicked **no longer exists** after the swap, so "focus that field" has to find the
  matching field again in the new DOM.
- The Edit button is **not** always near the form. In hriste the order's `EditFormComponent` sits inside a tab
  (`order/show/page_component.html.slim:32`), while the button is in the ViewComponent header. Siposervis
  (#2qc4) is moving the button to the bottom of the form right now.

## 2. Browser facts (spike: Chrome 159 headless, Safari 26.3, Firefox 162; real input via WebDriver Actions)

Scripts: `docs/proposed-changes/dblclick-to-edit-spike/` (`bundle exec ruby <script>.rb [chrome|safari]`).
`safari.rb` / `safari.html` put a disabled control next to an enabled copy of the same control, so the enabled
copy shows what the driver can deliver at all.

| Control (disabled)                             | `dblclick` reaches the form? | `pointerdown`/`pointerup` reach the form? |
|------------------------------------------------|------------------------------|-------------------------------------------|
| text, number, date, textarea, select           | **no** (all three)           | yes (all three)                           |
| checkbox, radio, file                          | **no**                       | yes (checkbox: all three; radio/file: Chrome) |
| `<button disabled>` (locked button-select)     | **no** (all three)           | yes (all three)                           |
| input in `<fieldset disabled>`                 | **no**                       | (same as above)                           |
| `readonly` input, link, plain text/span        | yes                          | yes                                       |

- **Safari 26.3:** the same as Chrome. A disabled control sends `pointerdown`/`pointerup` and nothing else
  (no `mousedown`/`mouseup`/`click`); its enabled copy sends all of them.
  safaridriver never synthesizes a real double-click (`detail` stays 1, so there is no `dblclick`, even on a `<span>`).
  That's a driver limit, not a browser one, and one more reason to detect the double-click from `pointerdown`
  timing rather than `event.detail` or `dblclick`. It also means the integration specs will run on Chrome.
- **Firefox 162:** the same as Chrome. A disabled control sends only `pointerdown`/`pointerup`; its enabled
  copy sends everything, including `dblclick`. That matches the current HTML spec, which blocks only
  `click`/`mousedown`/`mouseup` on disabled controls.

- With CSS `pointer-events: none` on disabled controls, `dblclick` lands on the wrapper for every type,
  but this **breaks drag-selecting text inside a disabled input**, which works in Chrome today. That makes it the
  worse option.
- A double-click on a disabled input still selects the word under the cursor (native behaviour).

## 3. Recommended design

**Rule: a double-click on a locked form does exactly what its Edit button does, and only when that button
is on the page and enabled.** No new permission logic is needed. CanCan, `disable_buttons` (hriste's
discarded order), `hide_buttons: :edit` and "no button on this page" all keep working, because no usable
button means nothing happens.

Parts:

1. **`dblclick-edit` Stimulus controller on the locked form element** (`FormElementComponent`, which already
   merges controllers into `data-controller`). The gem adds it only when the form is locked
   (`disabled`) and the record is persisted. Its value is `edit-path = edit_resource_path(resource)`. It lives on the
   element that the swap replaces, so it disconnects with the old form and doesn't come back on the edit form.
2. **Double-click detection from `pointerdown`:** two primary-button `pointerdown`s within 500 ms and
   ≤ 6 px of each other, in the same `.form-row`, with `pointerType` `mouse` or `pen` (touch, see Q3).
   Native `dblclick` isn't needed: `pointerdown` reaches the form from every element, disabled or not.
3. **Ignore** double-clicks that start on something interactive: `a[href]`, any enabled `button`, the copy button
   (`.copy-field-btn`), the trix "rozbalit" toggle (`[data-trix-target=trigger]`), anything with a `click->` action,
   and anything inside `[data-fa-dblclick-ignore]` (host escape hatch). The first click on a link has already
   started a Turbo visit, so the double-click can't win there anyway.
4. **Trigger:** find the button with
   `[data-action~="click->form#enable"][data-form-resource-path-value="<edit-path>"]` (not
   `[disabled]`, not `.disabled`) anywhere in the document, then call `button.click()`. Remember a
   *focus key* for the clicked field (part 5) and clear the word selection the double-click made.
   A flag stops a triple-click from firing twice.
5. **Focus the same field after the swap.** The focus key, best match first:
   1. the `name` of the named control in the clicked spot: the closest `input/select/textarea[name]`, or the
      first one in the row. This is exact even for `inline: true` rows that hold several fields;
   2. a row key the gem stamps on every row: `data-fa-field="<attr_name>"` from
      `render_form_row` / `field` / `custom_field`. `html_field` passes its `attr_name`, and a plain
      `custom_field` gets a key from its label;
   3. the row's index among the form's `.form-row`s.

   After the turbo stream renders, the controller finds the target in the new form and focuses the first focusable
   control in it (text-like fields get the caret at the end; trix uses `editor.focus()`). It hooks in with Turbo's
   documented `turbo:before-stream-render` event, wrapping `event.detail.render` and focusing once the
   original render resolves. Turbo's own `[autofocus]` support in streams doesn't fit: it only fires when
   nothing else has focus, and it would need a server param threaded through every field helper and host
   component.
6. **Hint (small):** on hover over a locked row, show `cursor: text` and a faint row background. The form gets
   a `title` ("Dvojklikem upravíte"). See Q5.
7. **Opt-in:** add `config.dblclick_to_edit` (default `false`), a per-form override
   `FormComponent.new(…, dblclick_edit: true/false)`, and the per-area `data-fa-dblclick-ignore`. Turn it on
   in hriste and siposervis (Q2).

## 4. Feasibility per input type

"Edit" = the double-click enters edit mode. "Focus" = the same field gets focus afterwards.

| Type (gem helper)                                        | Edit | Focus | Notes |
|----------------------------------------------------------|------|-------|-------|
| text / `text_field`, `password_field`                    | yes  | yes   | caret at end. Password is empty while locked; fine. |
| expandable text (`text_field expandable:`)               | yes  | yes   | textarea; caret at end. |
| number, date, datetime                                   | yes  | yes   | `setSelectionRange` throws on number/date, so just `focus()`. The date picker isn't opened (Q4). |
| textarea / `text_area_field`                             | yes  | yes   | caret at end. |
| select / `select_field`                                  | yes  | yes   | focus only; the dropdown isn't opened (Q4). |
| checkbox / `checkbox_field`, radio                       | yes  | yes   | must **not** toggle. The 2nd click lands on the old disabled box, so it doesn't. A slow 3rd click could toggle the new one; guard: swallow one `click` on the form for 400 ms after the swap. |
| button select / `button_select_field`                    | yes  | yes   | locked = one disabled `<button>` (no events, but `pointerdown` works). Focus the option whose `data-value` is the current value. Same 3rd-click guard. |
| rich text / `html_field` (trix)                          | yes  | yes   | locked = plain HTML, no control. Needs the row key (part 5.2). Links inside the text and "rozbalit" are ignored. Edit = `trix-editor`, `focus()`. |
| autocomplete (`Resource::AutocompleteComponent`)         | yes  | yes   | locked = a **link** to the record (ignored; double-click the label or the empty part of the row) or plain text. In edit mode, focusing an *empty* autocomplete opens its default suggestions (`autocomplete_controller#focus`). That's probably welcome. |
| datalist (`Shared::DatalistComponent`)                   | yes  | yes   | its input is never disabled; it behaves like a readonly field. |
| file input                                               | yes  | yes   | the gem has no file helper. Host file inputs inside `field` work like any disabled input. The picker can't be opened programmatically (and shouldn't be). Upload forms that are always enabled: N/A. |
| custom / slot fields (`field {}`, `custom_field`, `render_form_row`) | yes | partly | focus works if the content has a named control or a row key; otherwise edit mode only. Links and buttons in them are ignored. |
| field disabled on purpose (`disabled: true`, computed)   | yes  | no    | it is still disabled in edit mode; the form enters edit mode and nothing gets focus. Correct behaviour. |
| `readonly` field                                         | yes  | yes   | events fire normally. |
| form locked because the user lacks permission / `disable_buttons` / `hide_buttons: :edit` | no (by design) | — | no usable Edit button means nothing happens. |
| nested resources in one form (`with_resource`)           | yes  | yes   | it's one form; names are unique. |
| a second, separate form on the page (e.g. hriste ZDV tab) | no unless it has its own Edit button | — | the ZDV form is always editable anyway (N/A). |
| new / unsaved forms, modals (bulk-action forms)          | N/A  | —     | never locked. |
| list / grid views                                        | out of scope | — | inline cell edit is a different feature. |

## 5. What breaks or changes

- **Double-click to select a word for copying** (in a locked input or in rich text/custom text): you now get
  edit mode. Triple-click (select line) does too. Drag-select still works, and the copy button copies whole values.
  This is the main cost, and the reason the feature is opt-in.
- **Copy button:** ignored, so a double-click on it copies twice and stays locked (same as today).
- **Links in fields** (autocomplete record link, links in trix text, custom links): ignored. The first click
  navigates, as it does today.
- **Mobile / touch:** off in v1 (Q3). Double-tap collides with tap-to-follow and scrolling gestures, and touch
  users keep the Edit button.
- **Keyboard / accessibility:** locked fields are disabled, so they aren't focusable and a double-click has no
  keyboard equivalent at field level. The Edit button stays the accessible way in; nothing is removed. A
  keyboard shortcut (e.g. `e` on a show page) would be a separate small feature (Q6).
- **Scroll position:** a stream `replace` keeps the scroll position, and `focus()` scrolls only if the field moved
  out of view (copy buttons disappear and asterisks appear on required labels; the shift is minimal).
- **Slow server:** about one round-trip passes before the form unlocks, the same as with the button.

## 6. Size

| Part | Size |
|------|------|
| `dblclick-edit` Stimulus controller (detect, ignore, trigger the button, focus after swap, 3rd-click guard, trix/button-select focus) | M (~150 LOC JS) |
| Ruby: controller + edit-path value on locked `FormElementComponent`, `data-fa-field` row keys in `render_form_row` / `field` / `render_custom_field` / `html_field`, `config.dblclick_to_edit`, `FormComponent dblclick_edit:` | S |
| CSS hint (cursor + row hover) | XS |
| Integration specs (js: true) in the dummy app, one per type in §4, plus no-op cases (no button, `disable_buttons`, link, copy button, checkbox not toggled) | M |
| README section + turning it on in hriste and siposervis | XS |
| **Total** | **M, about 1–1.5 days** |

## 7. Open questions for Tomas (each with a recommendation)

1. ~~Safari / Firefox~~ **Resolved (2026-12-18):** Safari 26.3 and Firefox 162 send `pointerdown`/`pointerup` from
   disabled controls, just like Chrome (§2). The `pointer-events: none` fallback is not needed.
2. **Opt-in or default?** *Rec:* gem config `dblclick_to_edit`, default `false`, turned on in hriste and
   siposervis. It changes what a double-click does, and other hosts would get that silently.
3. **Touch devices?** *Rec:* no in v1 (mouse and pen only). Revisit if phone editing of long forms matters.
4. **Open the select dropdown / date picker after focus?** *Rec:* no, focus only. `showPicker()` needs fresh
   user activation and would feel surprising.
5. **Hover hint?** *Rec:* yes, subtle: `cursor: text` plus a faint row background on locked rows, and a `title` on
   the form. Without a hint nobody discovers the feature.
6. **Keyboard shortcut to enter edit mode?** *Rec:* not in this feature; a separate XS task if wanted.
7. **Forms without an Edit button** (a host form that is locked but has no pencil on the page): *Rec:* no
   double-click there, because "same as the button" is the safety rule. A host that wants it renders a button
   (or a hidden one).
8. **Coordination with #2qc4 (Edit button to the bottom):** the lookup in part 4 depends on the button keeping
   `click->form#enable` and `data-form-resource-path-value=edit path`. *Rec:* tell #2qc4 to keep those two
   attributes on the new button. Then nothing else needs to change.

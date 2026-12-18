# FlexiAdmin Rails

FlexiAdmin is a Rails engine that provides a flexible admin interface with modern JavaScript integration using Stimulus controllers and Turbo.

## Installation

**Gemfile**

1. Add to your `Gemfile`:

```ruby
gem 'flexi_admin', git: 'https://github.com/landovsky/flexi_admin.git', branch: 'main'
```

2. Run `bundle install`

## Setup

### Stylesheets

Add to `app/assets/stylesheets/application.scss`:

```scss
@import "flexi_admin.scss";
```

### JavaScript Integration

FlexiAdmin works with modern JavaScript bundlers. Choose your bundler below:

#### With esbuild (Recommended)

Add to `app/javascript/application.js`:

```javascript
import "flexi_admin"
```

**esbuild Configuration:**

The gem's Railtie automatically sets up NODE_PATH to include the FlexiAdmin JavaScript directory. If you're using a custom esbuild configuration, ensure it can resolve the gem's JavaScript:

```javascript
// esbuild.config.mjs
import * as esbuild from 'esbuild'
import path from 'path'

await esbuild.build({
  entryPoints: ['app/javascript/application.js'],
  bundle: true,
  sourcemap: true,
  format: 'esm',
  outdir: 'app/assets/builds',
  publicPath: '/assets',
  nodePaths: [
    './node_modules',
    // Path to gem JavaScript (adjust if needed)
    path.resolve('../flexi_admin/lib/flexi_admin/javascript')
  ]
})
```

Or set NODE_PATH in your package.json build script:

```json
{
  "scripts": {
    "build": "NODE_PATH=./node_modules:$(bundle show flexi_admin)/lib/flexi_admin/javascript esbuild app/javascript/*.* --bundle --sourcemap --format=esm --outdir=app/assets/builds"
  }
}
```

#### With webpack

Add to `app/javascript/application.js`:

```javascript
import "flexi_admin"
```

**Webpack Configuration:**

Update your webpack configuration to resolve the gem's JavaScript directory:

```javascript
// webpack.config.js
const path = require('path')

module.exports = {
  resolve: {
    modules: [
      path.resolve(__dirname, 'node_modules'),
      // Add gem JavaScript directory
      path.resolve(__dirname, '../flexi_admin/lib/flexi_admin/javascript')
    ]
  }
}
```

Or find the gem path dynamically:

```javascript
const { execSync } = require('child_process')
const gemPath = execSync('bundle show flexi_admin').toString().trim()

module.exports = {
  resolve: {
    modules: [
      'node_modules',
      path.join(gemPath, 'lib/flexi_admin/javascript')
    ]
  }
}
```

### Stimulus Controllers

FlexiAdmin includes 20 Stimulus controllers that automatically register when you import the gem's JavaScript:

#### Available Controllers

- `add-row` - Dynamically add rows to forms
- `autocomplete` - Autocomplete search fields
- `bulk-action` - Bulk selection with persistence across pagination
- `button-select` - Custom button selection controls
- `datalist` - Enhanced datalist inputs
- `dblclick-edit` - Double-click a locked form to open it for editing (opt-in, `config.dblclick_to_edit`)
- `delete` - Confirmation dialogs for delete actions
- `filter-auto-submit` - Auto-submit filters on change
- `floating-toc` - Floating table of contents navigation
- `form` - Enhanced form behavior
- `form-validation` - Client-side form validation
- `pagination` - Page navigation controls
- `sorting` - Column sorting
- `submit-button` - Locks a submit button while saving, then shows ✓ / ✕ until the form is touched
- `switch-view` - Toggle between list/grid views
- `tabs` - Keeps the open `TabsComponent` tab in the URL hash
- `toast` - Toast notification system
- `trix` - Rich text editor integration
- `uploads` - File upload handling

#### Usage in Views

Use controllers in your ERB templates with the `data-controller` attribute:

```erb
<div data-controller="flexi-admin--bulk-action"
     data-flexi-admin--bulk-action-scope-value="users">
  <!-- Your bulk action content -->
</div>
```

Controller naming convention: `flexi-admin--[controller-name]`

#### Example: Pagination

```erb
<nav data-controller="flexi-admin--pagination">
  <%= link_to "Previous",
      admin_users_path(page: @page - 1),
      data: {
        turbo_frame: "users_list",
        action: "flexi-admin--pagination#navigate"
      } %>
</nav>
```

#### Example: Bulk Actions with Selection

```erb
<div data-controller="flexi-admin--bulk-action"
     data-flexi-admin--bulk-action-scope-value="users">

  <%= check_box_tag "select_all", nil, false,
      data: { action: "flexi-admin--bulk-action#toggleAll" } %>

  <% @users.each do |user| %>
    <%= check_box_tag "user_ids[]", user.id, false,
        data: {
          action: "flexi-admin--bulk-action#toggle",
          flexi_admin__bulk_action_target: "checkbox"
        } %>
  <% end %>

  <%= button_to "Delete Selected",
      bulk_action_admin_users_path,
      data: {
        flexi_admin__bulk_action_target: "actionButton",
        confirm: "Are you sure?"
      } %>
</div>
```

#### Example: Autocomplete Search

```erb
<%= text_field_tag :search, params[:search],
    data: {
      controller: "flexi-admin--autocomplete",
      flexi_admin__autocomplete_url_value: autocomplete_admin_users_path,
      action: "input->flexi-admin--autocomplete#search"
    } %>
```

#### Example: Tabs on a show page

`FlexiAdmin::Components::Shared::TabsComponent` splits a long page into Bootstrap tabs. Every
pane is rendered up front (no lazy loading), so content behaves exactly as it did on one page.
The open tab is kept in the URL hash (`/orders/1#kalkulace`), so a reload or a shared link
reopens it.

```slim
= render FlexiAdmin::Components::Shared::TabsComponent.new(id: 'order') do |tabs|
  - tabs.with_tab(key: 'prehled', label: 'Přehled')
    = render Admin::Order::Show::EditFormComponent.new(resource)
  - tabs.with_tab(key: 'kalkulace', label: 'Kalkulace', count: calculations.size)
    = render Admin::OrderCalculation::ResourcesComponent.new(calculations, context_params:, parent: resource)
```

- `id:` prefixes the DOM ids (`order-tab-<key>`, `order-pane-<key>`). It must be unique on the page.
- `with_tab(key:, label:, count: nil, active: false)`: `count` renders a badge, and `active: true` opens that tab
  (the first tab otherwise).
- `remember: false` turns off the URL-hash memory, for example for a second tab set on the same page.
- `nav_class:` sets the classes on the `ul.nav-tabs` (default `mb-4`).

Requires Bootstrap 5's JavaScript (`data-bs-toggle="tab"`).

#### Submit button: lock, spinner, result

`submit` in forms and the bulk-action modal's "Spustit" button use the `submit-button` controller:

1. On submit the button locks (disabled, `aria-busy`), and a second submit of that form is
   dropped before it reaches Turbo. This covers double-clicks, Enter in a field and repeated
   `requestSubmit()` calls.
2. While the request runs, a spinner replaces the icon.
3. When the response arrives, the spinner becomes ✓ (`btn-success`) or ✕ (`btn-danger`). That stays
   until any field of the form fires `input` or `change`.

What counts as ✕: the `X-FlexiAdmin-Submit-Result` response header wins when present.
`ResourcesController#create`, `#update` and `#bulk_action` set it. It is needed because a
validation failure comes back as 200 plus a re-rendered form. Without the header, any non-2xx
status, a network failure or a Turbo error counts as ✕. In custom actions, call
`fa_submit_result(:error)` or answer with 422.

```erb
<%= submit 'Uložit' %>                                <%# on by default %>
<%= submit 'Uložit', submit_state: false %>           <%# legacy <input type="submit"> %>
<button type="submit" data-controller="submit-button">Odeslat</button>   <%# any other form %>
```

- Global opt-out: `FlexiAdmin::Config.configure { |c| c.submit_button_states = false }`.
  For a single modal, use `modal(context, submit_state: false)`.
- With states on, `submit` renders a `<button type="submit" name="commit" value="…">` instead of
  `<input type="submit">`, so `params[:commit]` stays the same. Test selectors that look for
  `input[type=submit]` need to change.
- Tunables (data attributes on the button): `-handoff-ms-value` (2000) is how long a result waits for the
  re-rendered form to pick it up. `-native-unlock-ms-value` (10000) unlocks non-Turbo submits that never
  leave the page (downloads). `-form-value` is a selector for a button outside its form, and
  `data-submit-button-success-class` / `-error-class` override the colours.
- Uses Bootstrap's `spinner-border` and the Bootstrap Icons `bi-check-lg` / `bi-x-lg`.
- Try it in the dummy app at `/admin/test/submit_button`, or on the Users list under Akce → Test submitu.

#### Blocked bulk-action modal: `modal(context, disabled: true)`

When the selection can't run the action, render the modal with `disabled: true` and explain why in the
body. The form fields (one `fieldset[disabled]` around the body) and "Spustit" are disabled. "Zrušit"
and the close × stay enabled, so the user can always cancel.

```erb
<%= modal(context, disabled: !selection.valid?) do %>
  <%= form do %> … <% end %>
<% end %>
```

Try it on the Users list under Akce → Test blokace.

#### Copy button on a form row

A disabled text field in a locked form gets a copy button by itself (it copies the input's value).
Any other row can ask for one with `copy:` and the exact value to copy. Its content can be a link,
badges or a component, so the value is given rather than read from the page. The button shows on
hover (or when focus is inside the row), whether or not the form is locked. `nil` / `false` / `""`
means no button.

```slim
= render_form_row :catalog_number, helpers.link_to(product.number, product_path),
                  label: 'Katalogové číslo', copy: product.number
= field :code, label: 'Kód', copy: code do
  span.badge = code
= custom_field BadgeComponent.new(code), label: 'Kód', copy: code
```

Uses the `copy-to-clipboard` controller with `data-copy-to-clipboard-text-value`. Try it in the
dummy app at `/admin/test/form_fields` (FF-060…062).

#### Edit button at the bottom of a locked form

A locked form (show page before Edit is clicked) shows **Upravit** at its bottom, where Uložit /
Zrušit sit once it is unlocked. `submit` draws it in place of the greyed-out Uložit / Zrušit, so a
form that calls `submit` whether or not it is locked gets it with no change. It fetches the edit
form into the form's frame, like the top-right pencil of `Resource::ViewComponent`.

```erb
<%= submit 'Uložit' %>                         <%# locked: Upravit; unlocked: Uložit + Zrušit %>
<%= submit 'Uložit' unless disabled %>          <%# a form that skips submit while locked… %>
<%= edit_button %>                             <%# …adds this line (draws nothing once unlocked) %>
<%= submit 'Uložit', edit_button: false %>      <%# this form keeps the greyed-out pair %>
```

- Default `edit_button_position = :both`: the top-right pencil of `Resource::ViewComponent` stays
  and the bottom button is added, so nothing a host had disappears. `:bottom` leaves the pencil
  out when the form drew its own Edit button (a form that never calls `submit` / `edit_button`
  keeps the pencil); good for short forms where both would be on screen at once. `:top` is the
  pre-0.0.8 layout (pencil only, greyed-out pair).
  `FlexiAdmin::Config.configure { |c| c.edit_button_position = :bottom }`
- The bottom button follows the page: `hide_buttons: :edit` hides it, `disable_buttons: true`
  greys it out with `disabled_message` as `data-tooltip`. The delete button stays top right. This
  works for the form in the page's `form` slot; a form rendered elsewhere on the page (in a tab
  after the component) does not see the page, so override `edit_button_permitted?` in that form
  component if the record must not be edited (`def edit_button_permitted? = super && !resource.discarded?`).
- No button (and the old greyed-out pair) when the record is not saved, has no edit route, or the
  user may not `:update` it (CanCan, in `FormComponent`).
- Label: I18n `flexi_admin.form.edit_button` (default "Upravit"); `edit_button('Změnit', icon: 'pencil', classes: 'ms-auto')`.
  Selector: `[data-testid="fa-edit-button"]`, row `.fa-edit-button-row`.

#### Double-click a locked form to edit it (opt-in)

On a long form the Edit button can be out of sight. With `dblclick_to_edit` on, a double-click on a
field of a locked form does what its Edit button does: the whole form opens for editing (the same
turbo-stream request), and the double-clicked field gets the cursor. From then on it is the usual
edit form (Uložit / Zrušit).

```ruby
FlexiAdmin::Config.configure { |c| c.dblclick_to_edit = true }   # off by default
```

```erb
<%= render Admin::Order::Show::EditFormComponent.new(order, dblclick_edit: false) %>  <%# this form: off %>
<div data-fa-dblclick-ignore>…</div>   <%# a double-click in here is left to the browser %>
```

- It does only what the Edit button may do: it looks up the enabled Edit button for the form's edit
  path (top-right pencil or the bottom one) and clicks it. No button (`hide_buttons: :edit`, no
  `:update` right) or a greyed-out one (`disable_buttons: true`) = a double-click does nothing.
- Every type the gem renders: text, number, date, textarea, select, checkbox, button select, rich
  text (trix), autocomplete, custom / `field` rows. A field that stays disabled when open (computed)
  opens the form without focusing anything. A checkbox or button select is not changed by the
  double-click.
- Left alone: links, enabled buttons, the copy button, the rich-text "rozbalit" toggle. Mouse and
  pen only: touch keeps the Edit button. Off by default because it takes over the double-click
  that selects a word (drag-select and the copy button still work).
- Hint: on hover a locked row shows a text cursor and a faint tint (`form[data-fa-dblclick-edit-ready]`),
  and the Edit buttons' tooltip says "Upravit (nebo dvojklik na formulář)"
  (I18n `flexi_admin.form.edit_dblclick_hint`).
- How: browsers send no `dblclick` (nor `click`) from a disabled control, so the controller counts
  two `pointerdown`s (Chrome, Safari, Firefox). The field is found again in the open form by its
  input name or its row's `data-fa-field` (field name; label for `custom_field`, or `field_key:`).
  Analysis: `docs/proposed-changes/dblclick-to-edit-analysis.md`.

#### Lists, show pages, forms and filters: options

```slim
/ list view
- selectable false                              / no checkbox column (default: on)
- column :role, label: 'Role', sortable: false  / no sort icon / link

/ show page header: leave out edit / delete (disable_buttons: only greys them)
= render FlexiAdmin::Components::Resource::ViewComponent.new(context, hide_buttons: :delete)  / or true, :edit, %i[edit delete]

/ form: labelled masked input, never echoes a value; autocomplete defaults to new-password
= password_field 'user[password]', label: 'Heslo', required: true
```

- An empty list shows "Žádné záznamy" under the header (I18n `flexi_admin.list.empty`).
- Form inputs get the id their label's `for` points to (`user[full_name]` → `user_full_name`), so
  `fill_in 'Jméno'` works. An `id:` you pass wins.
- Field errors are found for inputs named like the params (`user[full_name]` → `:full_name`, and
  `comment[user_id]` → the `:user` belongs_to error).
- Live search (opt-in): `FlexiAdmin::Config.configure { |c| c.live_search_delay = 350 }` makes the filter
  bar's search field submit 350 ms after the last keystroke. Default `0`: on blur / Enter only.
- Sort and page in the URL (opt-in): `FlexiAdmin::Config.configure { |c| c.list_url_state = :advance }`
  makes a header sort, a page link and the page-size select write `fa_sort` / `fa_order` /
  `fa_page` / `fa_per_page` into the browser URL, so a reload, Back from a detail page or a shared
  link shows the same rows. `:advance` adds a history entry per click (Back steps back through
  sorts, as a full-page sort would); `:replace` rewrites the current entry (Back leaves the list).
  Default `false`: the URL doesn't change. Only the page's own list writes the URL: a list
  embedded in a detail page leaves it alone. Your index action must already honour the params on
  a full page load (`order(fa_sort => fa_order) if fa_sorted?`,
  `paginate(**context_params.pagination)`), and if it overrides the list's `ViewComponent`
  template, the turbo-frame needs `data-fa-url-state=url_state`.

### Verification

To verify the JavaScript is loading correctly:

1. Start your Rails server
2. Open browser console
3. Check for Stimulus registration:

```javascript
// Should list all FlexiAdmin controllers
window.Stimulus.controllers
```

## Temporary Workarounds

Currently, the following manual steps are required:

### Modals Controller

Create a modals controller in your app:

```ruby
# app/controllers/modals_controller.rb
class ModalsController < AdminController
  include FlexiAdmin::Controllers::ModalsController
end
```

Add to routes:

```ruby
resources :modals, only: [] do
  get :show, on: :collection
end
```

## Development

See [TESTING.md](TESTING.md) for information on:
- Running the test suite
- Setting up the dummy app for development
- JavaScript build process
- Test coverage

## Documentation

- [TESTING.md](TESTING.md) - Testing guide and infrastructure
- [CI_REQUIREMENTS.md](CI_REQUIREMENTS.md) - CI/CD setup for esbuild
- [spec/dummy/README.md](spec/dummy/README.md) - Dummy app documentation

## License

This project is licensed under the MIT License.

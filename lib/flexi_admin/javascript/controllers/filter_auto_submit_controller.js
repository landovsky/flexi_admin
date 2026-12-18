import { Controller } from "@hotwired/stimulus";

// Connects to data-controller="filter-auto-submit"
//
// Submits the filter form when a select changes, when a text field loses focus with a new value,
// and (live search) `delay` ms after the last keystroke in the search field.
// data-filter-auto-submit-delay-value: debounce in ms (FlexiAdmin config live_search_delay, e.g.
// 350); 0, the default, keeps live search off, leaving blur / Enter.
export default class extends Controller {
  static values = { delay: { type: Number, default: 0 } };

  initialize() {
    this.initialValues = new Map();
    this.storageKey = 'filterAutoSubmit_openDropdowns';
  }

  connect() {
    this.getInputFields().forEach((field) => {
      this.initialValues.set(field, field.value);
    });

    this.reopenDropdowns();
    this.autofocusSearchField();
  }

  disconnect() {
    clearTimeout(this.debounceTimer);
  }

  autofocusSearchField() {
    const field = this.element.querySelector('input[type="text"], input[type="search"]');
    if (!field) return;
    // Focusing on load makes the browser pop its own form-history list (values typed into any
    // same-named field, e.g. "q", on other sites) over the page. Keep the focus, drop the list.
    field.setAttribute('autocomplete', 'off');
    field.focus();
    // after a live search the page comes back with the typed text: keep typing at its end
    const end = field.value.length;
    field.setSelectionRange?.(end, end);
  }

  // Live search: submit `delay` ms after the last keystroke in a text / search field.
  submitDebounced(event) {
    if (this.delayValue <= 0) return;
    if (!event.target.matches('input[type="text"], input[type="search"]')) return;

    clearTimeout(this.debounceTimer);
    this.debounceTimer = setTimeout(() => {
      // Record what was submitted: a blur before the page re-renders submits again only if more
      // was typed meanwhile (Turbo blurs the field as it renders, so those keys are not lost).
      this.initialValues.set(event.target, event.target.value);
      this.element.requestSubmit();
    }, this.delayValue);
  }

  reopenDropdowns() {
    const openDropdownIds = this.getOpenDropdownIds();
    if (openDropdownIds.length > 0) {
      setTimeout(() => {
        openDropdownIds.forEach((dropdownId) => {
          const button = this.element.querySelector(`#${dropdownId}`);
          if (button) {
            const dropdown = new bootstrap.Dropdown(button);
            dropdown.show();
          }
        });
        sessionStorage.removeItem(this.storageKey);
      }, 100);
    }
  }

  getOpenDropdownIds() {
    try {
      const stored = sessionStorage.getItem(this.storageKey);
      return stored ? JSON.parse(stored) : [];
    } catch (e) {
      return [];
    }
  }

  storeOpenDropdownIds(ids) {
    try {
      sessionStorage.setItem(this.storageKey, JSON.stringify(ids));
    } catch (e) {
    }
  }

  handleDropdownChange(event) {
    event.stopPropagation();

    const openDropdownIds = [];
    this.element.querySelectorAll('.dropdown-menu.show').forEach((menu) => {
      const button = menu.previousElementSibling;
      if (button && button.id) {
        openDropdownIds.push(button.id);
      }
    });

    this.storeOpenDropdownIds(openDropdownIds);

    this.element.requestSubmit();
  }

  submitOnBlur(event) {
    let field = null;

    if (event.target.matches('input, textarea')) {
      field = event.target;
    } else {
      field = event.target.querySelector('input, textarea');
    }

    if (!field) return;

    if (this.initialValues.get(field) !== field.value) {
      this.element.requestSubmit();
    }
  }

  getInputFields() {
    return Array.from(
      this.element.querySelectorAll('input[type="text"], input[type="search"], textarea')
    );
  }
}

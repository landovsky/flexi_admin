import { Controller } from "@hotwired/stimulus";

// Double-click to edit (config.dblclick_to_edit). On a locked form, a double-click on a field does
// what the page's Edit button does: the whole form opens for editing (same request, same turbo
// stream), then the double-clicked field gets the cursor.
//
// Why pointerdown and not dblclick: every field of a locked form is disabled, and browsers send no
// click / mousedown / dblclick from a disabled control, not even to its parents (Chrome 159, Safari
// 26.3, Firefox 162). pointerdown does reach the form, so two of them close together = double-click.
//
// Rules:
// - Only when the Edit button for this form's edit path is on the page and enabled. No button (no
//   permission, hide_buttons: :edit) or a disabled one (disable_buttons) = nothing happens.
// - Mouse and pen only; touch keeps the Edit button.
// - Links, enabled buttons, the copy button, the rich-text "rozbalit" toggle and anything inside
//   [data-fa-dblclick-ignore] are left alone.
//
// Connects to data-controller="dblclick-edit" (FormElementComponent adds it to a locked form).
const DOUBLE_CLICK_MS = 500;
const DOUBLE_CLICK_SLOP_PX = 6;
const AFTER_SWAP_CLICK_GUARD_MS = 400;
const IGNORE = [
  "a[href]",
  "button:not([disabled])",
  ".copy-field-btn",
  "[data-trix-target='trigger']",
  "[data-fa-dblclick-ignore]",
].join(", ");
const CARET_TYPES = ["text", "search", "email", "tel", "url", "password"];

export default class extends Controller {
  static values = { path: String };

  connect() {
    this.last = null;
    this.pending = false;
    this.onPointerDown = this.pointerDown.bind(this);
    this.element.addEventListener("pointerdown", this.onPointerDown);
    // The hover hint (cursor + row tint) only where a double-click would really do something.
    this.element.toggleAttribute("data-fa-dblclick-edit-ready", Boolean(this.editButton()));
  }

  disconnect() {
    this.element.removeEventListener("pointerdown", this.onPointerDown);
    this.element.removeAttribute("data-fa-dblclick-edit-ready");
  }

  pointerDown(event) {
    if (event.button !== 0 || !["mouse", "pen"].includes(event.pointerType)) return;

    const row = event.target.closest(".form-row");
    if (!row || !this.element.contains(row) || event.target.closest(IGNORE)) {
      this.last = null;
      return;
    }

    const last = this.last;
    const isDouble =
      last &&
      last.row === row &&
      event.timeStamp - last.time < DOUBLE_CLICK_MS &&
      Math.abs(event.clientX - last.x) <= DOUBLE_CLICK_SLOP_PX &&
      Math.abs(event.clientY - last.y) <= DOUBLE_CLICK_SLOP_PX;

    if (isDouble) {
      this.last = null;
      this.open(event.target, row);
    } else {
      this.last = { row, time: event.timeStamp, x: event.clientX, y: event.clientY };
    }
  }

  open(target, row) {
    const button = this.editButton();
    if (!button || this.pending) return;

    this.pending = true;
    setTimeout(() => (this.pending = false), 5000); // the request failed and the form stayed

    const frameId = this.element.closest("turbo-frame")?.id;
    if (frameId) focusAfterSwap(frameId, this.focusKey(target, row));
    window.getSelection()?.removeAllRanges(); // the word the double-click selected
    button.click();
  }

  // The page's Edit button for this form, if it is there and usable.
  editButton() {
    if (!this.pathValue) return null;

    const selector =
      `[data-action~="click->form#enable"]` +
      `[data-form-resource-path-value="${CSS.escape(this.pathValue)}"]`;
    return [...document.querySelectorAll(selector)].find(
      (button) => !button.matches("[disabled], .disabled, [aria-disabled='true']")
    );
  }

  // How to find the double-clicked field again in the new (editable) form.
  focusKey(target, row) {
    const named = "input[name]:not([type='hidden']), select[name], textarea[name]";
    const control = target.closest(named) || row.querySelector(named);
    const rows = [...this.element.querySelectorAll(".form-row")];

    return { name: control?.name, field: row.dataset.faField, index: rows.indexOf(row) };
  }
}

// The Edit button's turbo stream replaces the form's frame. Wrap that one render, then focus.
function focusAfterSwap(frameId, key) {
  const onStream = (event) => {
    if (event.target.getAttribute("target") !== frameId) return;

    document.removeEventListener("turbo:before-stream-render", onStream);
    const render = event.detail.render;
    event.detail.render = async (streamElement) => {
      await render(streamElement);
      focusField(document.getElementById(frameId), key);
    };
  };
  document.addEventListener("turbo:before-stream-render", onStream);
  setTimeout(() => document.removeEventListener("turbo:before-stream-render", onStream), 10000);
}

function focusField(frame, key) {
  if (!frame) return;

  const element = findTarget(frame, key);
  if (!element) return;

  element.focus();
  placeCaretAtEnd(element);
  guardClicks(frame);
}

function findTarget(frame, key) {
  if (key.name) {
    const byName = [...frame.querySelectorAll(`[name="${CSS.escape(key.name)}"]`)].find(isFocusable);
    if (byName) return byName;
  }

  let row = null;
  if (key.field) row = frame.querySelector(`.form-row[data-fa-field="${CSS.escape(key.field)}"]`);
  if (!row && key.index >= 0) row = frame.querySelectorAll(".form-row")[key.index];

  return row ? firstFocusableIn(row) : null;
}

function firstFocusableIn(row) {
  const candidates = [
    "trix-editor",
    ".button-select button.selected",
    "input:not([type='hidden']), select, textarea",
    "button",
  ];
  for (const selector of candidates) {
    const element = [...row.querySelectorAll(selector)].find(isFocusable);
    if (element) return element;
  }
  return null;
}

function isFocusable(element) {
  return !element.disabled && element.type !== "hidden" && element.getClientRects().length > 0;
}

function placeCaretAtEnd(element) {
  try {
    if (element.tagName === "TRIX-EDITOR" && element.editor) {
      element.editor.setSelectedRange(element.editor.getDocument().getLength() - 1);
    } else if (element.tagName === "TEXTAREA" || CARET_TYPES.includes(element.type)) {
      const end = element.value.length;
      element.setSelectionRange(end, end);
    }
  } catch (_error) {
    // number / date inputs have no caret API; focus is enough
  }
}

// A slow third click of a triple-click lands on the new, enabled form and would tick a checkbox or
// pick a button-select option. Swallow clicks for a moment after the swap.
function guardClicks(frame) {
  const swallow = (event) => {
    event.preventDefault();
    event.stopPropagation();
  };
  frame.addEventListener("click", swallow, true);
  setTimeout(() => frame.removeEventListener("click", swallow, true), AFTER_SWAP_CLICK_GUARD_MS);
}

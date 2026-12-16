import { Controller } from "@hotwired/stimulus"

// Copies a value and flashes ✓ on the button for 1.5 s.
// - data-copy-to-clipboard-text-value: copy this exact value (a form row whose content is a link,
//   badges, a component — see FormMixin#render_form_row `copy:`).
// - otherwise: copy the value of the input/textarea inside (a disabled field in a locked form).
export default class extends Controller {
  static values = { text: String }

  copy() {
    let text
    if (this.hasTextValue) {
      text = this.textValue
    } else {
      const input = this.element.querySelector("input, textarea")
      if (!input) return
      text = input.value
    }

    navigator.clipboard.writeText(text).then(() => {
      const icon = this.element.querySelector(".copy-field-btn i")
      if (!icon) return

      icon.classList.replace("bi-clipboard", "bi-check")
      setTimeout(() => icon.classList.replace("bi-check", "bi-clipboard"), 1500)
    })
  }
}

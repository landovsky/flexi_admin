import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    container: String,
    templateSelector: { type: String, default: '.dynamic-rows > .form-row' }
  }

  connect() {
    // Initialize remove button visibility on page load
    const containerSelector = this.containerValue || this.element.dataset.addRowContainerValue
    if (containerSelector) {
      const container = document.querySelector(containerSelector)
      if (container) {
        this.updateRemoveButtonsVisibility(container)
      }
    }
  }

  add(event) {
    event.preventDefault()

    const button = event.target.closest('button')
    const containerSelector = button?.dataset.addRowContainerValue || this.containerValue
    const templateSelector = button?.dataset.addRowTemplateSelectorValue || this.templateSelectorValue

    // Store the container selector on the controller element for future use
    if (containerSelector && !this.containerValue) {
      this.element.dataset.addRowContainerValue = containerSelector
      this.containerValue = containerSelector
    }

    const container = document.querySelector(containerSelector)
    if (!container) {
      return
    }

    // Get only direct children matching the template selector
    const templates = Array.from(container.children).filter(child =>
      child.matches(templateSelector)
    )

    if (templates.length === 0) {
      return
    }

    const lastTemplate = templates[templates.length - 1]
    const clone = lastTemplate.cloneNode(true)

    // Mark the cloned row as removable
    clone.dataset.removable = 'true'

    const inputs = clone.querySelectorAll('input, select, textarea')
    inputs.forEach(input => {
      if (input.name) {
        const oldName = input.name
        input.name = input.name.replace(/\[(\d+)\]/g, (match, num) => {
          return `[${parseInt(num) + 1}]`
        })
        // The form helpers derive the id (and the label's `for`) from the name; follow the new
        // name so the clone does not duplicate the original row's ids.
        if (input.id && input.id === this.domId(oldName)) {
          const newId = this.domId(input.name)
          clone.querySelectorAll(`label[for="${input.id}"]`).forEach(label => { label.htmlFor = newId })
          input.id = newId
        }
      }
      // Clear values for new row
      if (input.tagName === 'SELECT') {
        input.selectedIndex = 0
      } else {
        input.value = ''
      }

      input.classList.remove('is-invalid')
      const feedback = input.closest('.field-wrapper')?.querySelector('.invalid-feedback')
      if (feedback) feedback.remove()
    })

    const labels = clone.querySelectorAll('label')
    labels.forEach(label => {
      if (label.textContent) {
        label.textContent = label.textContent.replace(/(\d+)/g, (match, num) => {
          return parseInt(num) + 1
        })
      }
    })

    container.appendChild(clone)
    this.updateRemoveButtonsVisibility(container)
  }

  // Same as Rails' sanitize_to_id / FormMixin#field_dom_id: 'items[0][name]' -> 'items_0_name'
  domId(name) {
    return name.replace(/\]/g, '').replace(/[^-a-zA-Z0-9:.]/g, '_')
  }

  remove(event) {
    event.preventDefault()

    const button = event.target.closest('button')
    const templateSelector = button?.dataset.addRowTemplateSelectorValue || this.templateSelectorValue || '.form-row'

    const row = event.target.closest(templateSelector)
    if (row) {
      const container = row.parentElement
      const rows = container.querySelectorAll(templateSelector)

      // Prevent removing the last row
      if (rows.length <= 1) {
        return
      }

      row.remove()
      this.updateRemoveButtonsVisibility(container)
    }
  }

  updateRemoveButtonsVisibility(container) {
    const templateSelector = this.templateSelectorValue || '.form-row'
    const rows = Array.from(container.children).filter(child =>
      child.matches(templateSelector)
    )
    const removeButtons = container.querySelectorAll('button[data-action*="add-row#remove"]')

    const shouldShow = rows.length > 1
    removeButtons.forEach(button => {
      button.style.display = shouldShow ? '' : 'none'
    })
  }
}

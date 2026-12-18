# frozen_string_literal: true

# with single field (inline: false)
# form-row
#   col-12 col-md-3
#     label
#   col-12 col-md-9
#     field-wrapper
#       field
#       validation-error (if field_errors(attr_name).present?)

# with multiple fields (inline: true)
# form-row
#   col-12 col-md-3
#     label
#   col-12 col-md-9 inline-field-wrapper
#     field-wrapper
#       field
#       validation-error (if field_errors(attr_name).present?)
#     field-wrapper
#       field
#       validation-error (if field_errors(attr_name).present?)

module FlexiAdmin::Components::Resource
  module FormMixin
    include FlexiAdmin::Components::Helpers::ResourceHelper

    attr_reader :resource, :disabled, :inline, :parent_resource

    # Form does not render; fields do.
    # TODO: allow setting label_col/field_col for non-modal forms (e.g. via FormComponent initialize)
    def form(url: resource_path(resource), css_class: 'myForm section', method: :patch, label_col: 'col-md-3', field_col: 'col-md-9', **html_options, &block)
      previous_label_col = @label_col
      previous_field_col = @field_col
      previous_edit_button_drawn = @edit_button_drawn
      @label_col = label_col
      @field_col = field_col
      @edit_button_drawn = false # one bottom Edit button per form (#edit_button)

      render FlexiAdmin::Components::Resource::FormElementComponent.new(resource, url:, css_class:, method:,
                                                                        dblclick_edit_path:, **html_options) do |component|
        component.with_fields do
          capture(&block)
        end
      end
    ensure
      @label_col = previous_label_col
      @field_col = previous_field_col
      @edit_button_drawn = previous_edit_button_drawn
    end

    def select_field(attr_name, options:, label: nil, value: nil, **html_options)
      field = render_select(attr_name, value:, options:, **html_options)
      field_wrapper = render_field_wrapper(field, attr_name)

      inline ? field_wrapper : render_form_row(attr_name, field_wrapper, label:, required: html_options[:required])
    end

    def button_select_field(attr_name, options:, label: nil, value: nil, **html_options)
      field = render_button_select(attr_name, options:, value:, disabled:, **html_options)
      field_wrapper = render_field_wrapper(field, attr_name)

      inline ? field_wrapper : render_form_row(attr_name, field_wrapper, label:, required: html_options[:required])
    end

    def text_field(attr_name, label: nil, value: nil, expandable: false, **html_options)
      field = if expandable
        render_expandable_field(attr_name, value, html_options)
      else
        text_field_tag(attr_name, value:, **html_options)
      end
      field_wrapper = render_field_wrapper(field, attr_name)

      inline ? field_wrapper : render_form_row(attr_name, field_wrapper, label:, required: html_options[:required])
    end

    def text_field_tag(attr_name, value: nil, **html_options)
      render_standard_field(:text, attr_name, value, html_options)
    end

    # A masked input in the usual labelled row with errors. Never echoes a value (not even a virtual
    # password the resource keeps after a failed save). autocomplete defaults to 'new-password' so
    # the browser does not autofill the saved one; pass autocomplete: 'current-password' for sign-in.
    #
    #   = password_field 'user[password]', label: 'Heslo', required: true
    def password_field(attr_name, label: nil, **html_options)
      html_options = html_options.reverse_merge(autocomplete: 'new-password').merge(value: nil)
      field = render_standard_field(:password, attr_name, nil, html_options)
      field_wrapper = render_field_wrapper(field, attr_name, copy_button: false)

      inline ? field_wrapper : render_form_row(attr_name, field_wrapper, label:, required: html_options[:required])
    end

    def number_field(attr_name, label: nil, value: nil, step: 0.01, **html_options)
      field = render_standard_field(:number, attr_name, value, html_options.merge(step: step.to_s))
      field_wrapper = render_field_wrapper(field, attr_name)

      inline ? field_wrapper : render_form_row(attr_name, field_wrapper, label:, required: html_options[:required])
    end

    def checkbox_field(attr_name, label: nil, checked: nil, **html_options)
      checkbox = checkbox_field_tag(attr_name, checked:, **html_options)
      field_wrapper = render_field_wrapper(checkbox, attr_name)

      inline ? field_wrapper : render_form_row(attr_name, field_wrapper, label:, required: html_options[:required])
    end

    def checkbox_field_tag(attr_name, checked: nil, **html_options)
      val = checked.is_a?(Proc) ? checked.call : resource.try(attr_name) || checked
      hidden__field = hidden_field(attr_name, value: 0)

      options = {
        type: 'checkbox',
        name: attr_name,
        id: field_dom_id(attr_name),
        class: 'form-check-input',
        value: 1,
        checked: val,
        disabled:
      }.merge(html_options)

      checkbox = content_tag(:input, nil, options)

      hidden__field + checkbox
    end

    def hidden_field(attr_name, value: nil, **html_options)
      html_options = { type: 'hidden', name: attr_name, value: }.merge(html_options)
      content_tag(:input, nil, html_options)
    end

    def date_field(attr_name, label: nil, value: nil, **html_options)
      field = render_standard_field(:date, attr_name, value, html_options.merge(style: 'max-width: 180px;'))
      field_wrapper = render_field_wrapper(field, attr_name)

      inline ? field_wrapper : render_form_row(attr_name, field_wrapper, label:, required: html_options[:required])
    end

    def datetime_field(attr_name, label: nil, value: nil, **html_options)
      field = render_standard_field(:datetime, attr_name, value, html_options.merge(style: 'max-width: 180px;'))
      field_wrapper = render_field_wrapper(field, attr_name)

      inline ? field_wrapper : render_form_row(attr_name, field_wrapper, label:, required: html_options[:required])
    end

    def text_area_field(attr_name, label: nil, value: nil, **html_options)
      field = text_area_field_tag(attr_name, value:, **html_options)
      field_wrapper = render_field_wrapper(field, attr_name)

      inline ? field_wrapper : render_form_row(attr_name, field_wrapper, label:, required: html_options[:required])
    end

    def text_area_field_tag(attr_name, value: nil, **html_options)
      content_tag(:textarea, value, { id: field_dom_id(attr_name) }.merge(html_options).merge(name: attr_name, class: 'form-control'))
    end

    # Trix field
    def html_field(attr_name, label: nil, value: nil, **html_options)
      custom_field(FlexiAdmin::Components::Shared::TrixComponent.new(attr_name:, value:, disabled:), label:,
                   field_key: attr_name, **html_options)
    end

    def header(label, description: nil)
      header_and_description = []
      header_and_description << content_tag(:div, class: 'header') { label }
      header_and_description << content_tag(:div, class: 'description') { description } if description.present?

      content_tag(:div, class: 'form-row d-flex flex-column gap-2') do
        concat content_tag(:div, class: 'col-12') { header_and_description.join.html_safe }
      end
    end

    # copy: a value to copy — draws the copy button next to the component (see render_form_row).
    # field_key: names the row for double-click to edit (data-fa-field); defaults to the label.
    def custom_field(view_component_instance, label: nil, copy: nil, field_key: nil, **html_options, &block)
      label ||= view_component_instance.class.name.demodulize.humanize unless label == false
      value = block_given? ? capture(&block) : view_component_instance

      render_custom_field(view_component_instance, label, html_options, value, copy:, field_key: field_key || label.presence)
    end

    # submit_state: lock on submit, spinner while saving, then ✓ / ✕ until the form is touched
    # (submit_button_controller.js). Defaults to config.submit_button_states; pass false for the
    # legacy <input type="submit">.
    #
    # On a locked form this draws the Edit button (#edit_button) in place of the greyed-out
    # Uložit / Zrušit, when there is one to draw (see #edit_button). edit_button: false keeps the
    # greyed-out pair for this form; config.edit_button_position = :top keeps it everywhere.
    def submit(label = 'Uložit', cancel_button: true, cancel_button_url: nil, icon: nil, classes: '',
               submit_state: FlexiAdmin::Config.configuration.submit_button_states, edit_button: true)
      return edit_button_row if edit_button && edit_button_available?

      submit_button = if submit_state
        stateful_submit_button(label, icon:, classes:)
      elsif icon.present?
        helpers.content_tag(:button, class: 'btn btn-primary ' + classes, disabled: disabled) do
          content = []
          content << helpers.content_tag(:i, '', class: "bi bi-#{icon} me-2")
          content << label
          content.join.html_safe
        end
      else
        helpers.submit_tag(label, class: 'btn btn-primary ' + classes, disabled:)
      end

      cancel_btn = render_cancel_button(cancel_button_url) if cancel_button

      content_tag(:div, class: 'form-row d-flex gap-3') do
        concat submit_button
        concat cancel_btn if cancel_btn
      end
    end

    # The Edit button of a locked form, at its bottom where Uložit / Zrušit sit once it is unlocked:
    # it fetches the edit form into the form's frame, like the top-right pencil of
    # Resource::ViewComponent. #submit draws it by itself; call it in a form that skips #submit
    # while locked:
    #
    #   = submit 'Uložit' unless disabled
    #   = edit_button
    #
    # Draws nothing (so it is safe to leave in) when the form is open, was already given one, the
    # record has no edit path (not saved yet, no edit route), the user may not update it (CanCan,
    # FormComponent), the show page hides its Edit button (hide_buttons: :edit) or
    # config.edit_button_position is :top. Greyed out, with the page's disabled_message as its
    # tooltip, when the page greys out its buttons (disable_buttons: true).
    def edit_button(label = I18n.t('flexi_admin.form.edit_button', default: 'Upravit'), icon: 'pencil-square', classes: '')
      return ''.html_safe unless edit_button_available?

      edit_button_row(label, icon:, classes:)
    end

    # A <button> (not <input>) so the controller can swap the indicator in front of the label.
    # name/value match submit_tag, so params[:commit] stays the same for hosts that read it.
    def stateful_submit_button(label, icon: nil, classes: '')
      indicator = icon.present? ? helpers.content_tag(:i, '', class: "bi bi-#{icon} me-2") : ''.html_safe

      helpers.content_tag(:button, type: 'submit', name: 'commit', value: label,
                                   class: 'btn btn-primary ' + classes, disabled:,
                                   data: { controller: 'submit-button' }) do
        helpers.safe_join([
          helpers.content_tag(:span, indicator, class: 'fa-submit-indicator', data: { 'submit-button-target': 'indicator' }),
          helpers.content_tag(:span, label, class: 'fa-submit-label')
        ])
      end
    end

    def add_row_button(container:, template_selector: '.dynamic-rows > .form-row:has(input, select, textarea)', label: I18n.t('flexi_admin.form.add_row_button'), icon: 'plus', classes: '')
      button = if icon.present?
        content_tag(:button, class: 'btn btn-outline-secondary ' + classes, type: 'button',
                    data: { action: 'click->add-row#add',
                            'add-row-container-value': container,
                            'add-row-template-selector-value': template_selector }) do
          content = []
          content << content_tag(:i, '', class: "bi bi-#{icon} me-2")
          content << label
          content.join.html_safe
        end
      else
        content_tag(:button, label, class: 'btn btn-outline-secondary ' + classes, type: 'button',
                    data: { action: 'click->add-row#add',
                            'add-row-container-value': container,
                            'add-row-template-selector-value': template_selector })
      end

      content_tag(:div, class: 'form-row') do
        content_tag(:div, class: 'col-12') { button }
      end
    end

    def remove_row_button(icon: 'trash', classes: '')
      content_tag(:button, class: 'btn btn-outline-danger btn-sm ' + classes, type: 'button',
                  data: { action: 'click->add-row#remove',
                          'add-row-template-selector-value': '.form-row' }) do
        content = []
        content << content_tag(:i, '', class: "bi bi-#{icon}")
        content.join.html_safe
      end
    end

    def columns(**html_options, &block)
      previous_column_row_counts = @column_row_counts
      @column_row_counts = []
      content = capture(&block)
      max_rows = @column_row_counts.max || 1
      col_count = @column_row_counts.size

      css_classes = ['form-columns']
      css_classes << html_options.delete(:class) if html_options[:class]

      style = "grid-template-rows: repeat(#{max_rows}, auto); grid-template-columns: repeat(#{col_count}, 1fr);"
      existing_style = html_options[:style]
      style = "#{existing_style} #{style}" if existing_style

      content_tag(:div, content, html_options.merge(class: css_classes.join(' '), style:))
    ensure
      @column_row_counts = previous_column_row_counts
    end

    def column(**html_options, &block)
      previous_inside_column = @inside_column
      @inside_column = true
      @current_column_row_count = 0
      content = capture(&block)
      @column_row_counts << @current_column_row_count

      css_classes = ['form-column']
      css_classes << html_options.delete(:class) if html_options[:class]

      content_tag(:div, content, html_options.merge(class: css_classes.join(' ')))
    ensure
      @inside_column = previous_inside_column
    end

    def with_resource(resource)
      previous_resource = @resource
      @resource = resource
      yield
    ensure
      @resource = previous_resource
    end

    private

    # A locked form of a saved record the user may edit, on a page that does not hide its Edit button.
    def edit_button_available?
      return false unless disabled && FlexiAdmin::Config.configuration.edit_button_at_bottom?
      return false if @edit_button_drawn || EditButtonContext.current&.hidden?
      return false unless resource_persisted? && edit_button_permitted?

      edit_button_path.present?
    end

    # Hook: FormComponent asks CanCan. Override it in a form component to keep the bottom button off a
    # record that must not be edited (hriste: a discarded order whose form is outside the page's slot,
    # so disable_buttons does not reach it):
    #
    #   def edit_button_permitted? = super && !resource.discarded?
    def edit_button_permitted?
      true
    end

    def edit_button_path
      return @edit_button_path if defined?(@edit_button_path)

      @edit_button_path = begin
        edit_resource_path(resource)
      # NameError: a FormMixin host outside a component has no main_app to look the route up in.
      rescue NameError, ActionController::UrlGenerationError
        nil
      end
    end

    def edit_button_row(label = I18n.t('flexi_admin.form.edit_button', default: 'Upravit'), icon: 'pencil-square', classes: '')
      page = EditButtonContext.current
      page&.drawn!
      @edit_button_drawn = true
      greyed_out = page&.disabled

      content = safe_join([(content_tag(:i, '', class: "bi bi-#{icon} me-2") if icon.present?), label].compact)
      button = if greyed_out
        content_tag(:button, content, type: 'button', disabled: true, 'aria-disabled': 'true',
                                      class: "btn btn-outline-primary disabled btn-with-tooltip #{classes}".strip,
                                      data: { tooltip: page.message, testid: 'fa-edit-button' })
      else
        content_tag(:button, content, type: 'button', class: "btn btn-outline-primary #{classes}".strip,
                                      title: dblclick_edit_hint,
                                      data: { controller: 'form', action: 'click->form#enable',
                                              'form-resource-path-value': edit_button_path,
                                              testid: 'fa-edit-button' })
      end

      content_tag(:div, button, class: 'form-row d-flex gap-3 fa-edit-button-row')
    end

    # The edit path the double-click controller looks the page's Edit button up by
    # (dblclick_edit_controller.js); nil = no double-click to edit on this form. Only a locked form
    # of a saved record gets one: an editable form needs none, and an unsaved one has no edit path.
    # Nor does a form in a show page's slot whose Edit button the page hides or greys out
    # (EditButtonContext); the controller would find no usable button there anyway, and this keeps
    # the hook out of the page. Forms outside the slot rely on that runtime check.
    def dblclick_edit_path
      return unless disabled && dblclick_edit? && resource.present? && resource_persisted? && edit_button_permitted?

      page = EditButtonContext.current
      return if page&.hidden? || page&.disabled

      edit_button_path
    end

    # The Edit buttons' tooltip when a double-click opens the form too.
    def dblclick_edit_hint
      return unless dblclick_edit?

      I18n.t('flexi_admin.form.edit_dblclick_hint', default: 'Upravit (nebo dvojklik na formulář)')
    end

    def dblclick_edit?
      enabled = instance_variable_defined?(:@dblclick_edit) ? @dblclick_edit : nil
      enabled.nil? ? FlexiAdmin::Config.configuration.dblclick_to_edit : enabled
    end

    # Cancel on a saved record swaps the form back to its read-only version (form#disable fetches the
    # edit path as a turbo-stream). An unsaved record (new form, or the new form re-rendered after a
    # failed validation) has no edit path, so Cancel leaves for the resource list instead; without a
    # list route there is nowhere sensible to go and Cancel is omitted rather than crashing the render.
    def render_cancel_button(cancel_button_url)
      if cancel_button_url.nil? && !resource_persisted?
        list_path = resources_list_path
        return unless list_path

        return cancel_link(list_path)
      end

      content_tag(:button, 'Zrušit', class: 'btn btn-outline-secondary',
                                     disabled:,
                                     data: { controller: 'form',
                                             action: 'click->form#disable',
                                             'form-resource-path-value': cancel_button_url ||
                                                                         edit_resource_path(resource, fa_form_disabled: true) })
    end

    # An <a> has no disabled attribute, so a disabled form gets Bootstrap's disabled-link treatment
    # (no href, not focusable, announced as disabled) to match the disabled <button> variant.
    def cancel_link(path)
      if disabled
        content_tag(:a, 'Zrušit', class: 'btn btn-outline-secondary disabled', role: 'link',
                                  'aria-disabled': 'true', tabindex: '-1')
      else
        content_tag(:a, 'Zrušit', href: path, class: 'btn btn-outline-secondary')
      end
    end

    def resource_persisted?
      !resource.respond_to?(:persisted?) || resource.persisted?
    end

    def resources_list_path
      resources_path
    rescue NoMethodError, ActionController::UrlGenerationError
      nil
    end

    def render_expandable_field(attr_name, value, html_options)
      val, input_classes, resolved_disabled = resolve_field_attrs(attr_name, value, html_options, extra_class: 'expandable-field')
      data = {
        controller: 'expandable-field',
        action: 'input->expandable-field#resize blur->form-validation#handleInvalid keyup->form-validation#handleInvalid'
      }
      merge_model_error!(data, attr_name)

      content_tag(:textarea, val, {
        name: attr_name, id: field_dom_id(attr_name), class: input_classes, rows: 1, data:, disabled: resolved_disabled
      }.merge(html_options.except(:disabled)))
    end

    def render_standard_field(type, attr_name, value, html_options)
      val, input_classes, resolved_disabled = resolve_field_attrs(attr_name, value, html_options)
      data = {
        action: 'blur->form-validation#handleInvalid keyup->form-validation#handleInvalid'
      }
      merge_model_error!(data, attr_name) unless type == :submit

      return ''.html_safe if type == :submit

      content_tag(:input, nil, {
        type:, name: attr_name, id: field_dom_id(attr_name), value: val, class: input_classes, data:, disabled: resolved_disabled
      }.merge(html_options.except(:disabled)))
    end

    def resolve_field_attrs(attr_name, value, html_options, extra_class: nil)
      val = value.is_a?(Proc) ? value.call : resource.try(attr_name) || value
      input_classes = ['form-control', extra_class].compact.join(' ')
      input_classes += ' is-invalid' if resource.present? && attr_name.present? && field_errors(attr_name).present?
      resolved_disabled = html_options[:disabled] || disabled
      [val, input_classes, resolved_disabled]
    end

    # copy_button: false skips the copy button a locked form puts on each field (a password is empty).
    def render_field_wrapper(field, attr_name, copy_button: true)
      content_tag(:div, class: inline ? 'inline-field' : 'field-wrapper') do
        content = []
        if disabled && attr_name.present? && copy_button
          content << content_tag(:div, class: 'copy-field-wrapper', data: { controller: 'copy-to-clipboard' }) do
            field_content = []
            field_content << field
            field_content << content_tag(:button, type: 'button', class: 'copy-field-btn', tabindex: -1,
                                         data: { action: 'click->copy-to-clipboard#copy' }) do
              content_tag(:i, '', class: 'bi bi-clipboard')
            end
            field_content.join.html_safe
          end
        else
          content << field
        end
        if resource.present? && attr_name.present?
          content << content_tag(:div, class: 'invalid-feedback') do
            field_errors(attr_name).join(' ')
          end
        end

        content.join.html_safe
      end
    end

    def render_select(attr_name, options:, value: nil, **html_options)
      data = {
        action: 'blur->form-validation#handleInvalid change->form-validation#handleInvalid'
      }
      merge_model_error!(data, attr_name)

      selected = value.is_a?(Proc) ? value.call : resource.try(attr_name) || value

      content = []
      content << content_tag(:select,
                              {
                                name: attr_name,
                                id: field_dom_id(attr_name),
                                class: 'form-select',
                                data: data,
                                disabled:
                              }.merge(html_options)) do
        options_for_select(options, selected: selected, disabled: 'disabled')
      end
      if resource.present? && attr_name.present?
        content << content_tag(:div, class: 'invalid-feedback') do
          field_errors(attr_name).join(' ')
        end
      end

      content.join.html_safe
    end

    # copy: a value to copy — draws the copy button next to the block's content (see render_form_row).
    def field(attr_name, label: nil, inline: false, copy: nil, **html_options, &block)
      label ||= attr_name.to_s.humanize unless label == false
      @inline = inline
      content = capture(&block)

      render_form_row(attr_name, content, label:, copy:, **html_options)
    end

    def render_button_select(attr_name, options:, value: nil, resource: nil, **html_options)
      res = resource.present? ? resource : @resource
      val = value.is_a?(Proc) ? value.call : res.try(attr_name) || value

      render(FlexiAdmin::Components::Resource::ButtonSelectComponent.new(res,
                                                                         attr_name,
                                                                         options,
                                                                         disabled:,
                                                                         form: @form,
                                                                         value: val,
                                                                         **html_options))
    end

    # A labelled row around any content (a link, badges, a field wrapper).
    #
    # copy: the value the copy button puts on the clipboard. The row's content may not hold the
    # value as text (a link to a catalogue product, a badge), so it is given explicitly. The button
    # shows whether or not the form is locked; nil/false/blank = no button. Independent of the
    # automatic copy button that a disabled text field gets while the whole form is locked.
    #
    #   = render_form_row :catalog_number, link_to(product.number, product_path),
    #                     label: 'Katalogové číslo', copy: product.number
    def render_form_row(attr_name, field_html, label:, required: false, copy: nil, **html_options)
      label ||= attr_name.to_s.humanize unless label == false
      @current_column_row_count += 1 if @inside_column
      field_html = with_copy_button(field_html, copy) if copy.present?

      row_classes = ['form-row']
      label_col = @label_col || 'col-md-3'
      field_col = @field_col || 'col-md-9'

      content_tag(:div, with_field_key(html_options, attr_name).merge(class: row_classes.join(' '))) do
        lbl = label
        lbl += ' *' if required && !disabled

        if @inside_column
          concat content_tag(:div, class: 'col-12') { label_tag(attr_name, lbl) } unless label == false
          concat content_tag(:div, class: inline ? 'col-12 inline-field-wrapper' : 'col-12') { field_html }
        else
          resolved_field_col = label == false ? 'col-md-12' : field_col
          concat content_tag(:div, class: "col-12 #{label_col}") { label_tag(attr_name, lbl) } unless label == false
          concat content_tag(:div, class: inline ? "col-12 #{resolved_field_col} inline-field-wrapper" : "col-12 #{resolved_field_col}") {
                  field_html
                }
        end
      end
    end

    def render_custom_field(view_component_instance, label, html_options, _value, copy: nil, field_key: nil)
      @current_column_row_count += 1 if @inside_column
      rendered = render(view_component_instance)
      rendered = with_copy_button(rendered, copy) if copy.present?

      row_classes = ['form-row']
      label_col = @label_col || 'col-md-3'
      field_col = @field_col || 'col-md-9'

      content_tag(:div, with_field_key(html_options, field_key).merge(class: row_classes.join(' '))) do
        if @inside_column
          unless label == false
            concat content_tag(:div, class: 'col-12') { label_tag('autocomplete', label) }
          end
          concat content_tag(:div, class: 'col-12') { rendered }
        else
          unless label == false
            concat content_tag(:div, class: "col-12 #{label_col}") {
                    label_tag('autocomplete', label)
                  }
          end
          resolved_field_col = label == false ? 'col-md-12' : field_col
          concat content_tag(:div, class: "col-12 #{resolved_field_col}") { rendered }
        end
      end
    end

    # Inline wrapper: the button sits right after the content instead of over an input's right edge.
    def with_copy_button(content, value)
      content_tag(:span, class: 'copy-field-wrapper copy-field-wrapper--inline',
                         data: { controller: 'copy-to-clipboard', copy_to_clipboard_text_value: value.to_s }) do
        safe_join([
                    content,
                    content_tag(:button, type: 'button', class: 'copy-field-btn', tabindex: -1,
                                         title: I18n.t('flexi_admin.form.copy', default: 'Kopírovat'),
                                         'aria-label': I18n.t('flexi_admin.form.copy', default: 'Kopírovat'),
                                         data: { action: 'click->copy-to-clipboard#copy' }) do
                      content_tag(:i, '', class: 'bi bi-clipboard')
                    end
                  ])
      end
    end

    # data-fa-field on a row: after a double-click opens the form, the new form is new DOM, and a row
    # whose locked version holds no named input (rich text, an autocomplete link, a button select)
    # is found again by this key (dblclick_edit_controller.js).
    def with_field_key(html_options, key)
      return html_options if key.blank? || key == false

      html_options.merge(data: (html_options[:data] || {}).merge(fa_field: key.to_s))
    end

    # The id label_tag(attr_name) points its `for` at (Rails' sanitize_to_id), so clicking the label
    # focuses the input and Capybara can fill_in by label: 'user[full_name]' -> 'user_full_name'.
    # An id: in html_options still wins.
    def field_dom_id(attr_name)
      attr_name.to_s.delete(']').tr('^-a-zA-Z0-9:.', '_').presence
    end

    def merge_model_error!(data, attr_name)
      return if resource.blank?
      return if attr_name.blank?

      data.merge!(validation_error: field_errors(attr_name).join(' ')) if resource.errors.present?
    end

    # The model keeps errors on the attribute (:full_name), while fields are usually named like the
    # params ('user[full_name]'). Tries the name as given first (hosts that copy errors under field
    # names keep working), then the attribute in the last brackets, then for a belongs_to picker
    # ('comment[user_id]') the association Rails reports on (:user).
    def field_errors(attr_name)
      name = attr_name.to_s
      attribute = name[/\[(\w+)\]\z/, 1] || name
      keys = [name, attribute]
      keys << attribute.delete_suffix('_id') if attribute.end_with?('_id')

      keys.uniq.each do |key|
        messages = resource.errors[key]
        return messages if messages.present?
      end
      []
    end
  end
end

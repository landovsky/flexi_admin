# frozen_string_literal: true

module FlexiAdmin::Components::Resource
  class FormElementComponent < FlexiAdmin::Components::BaseComponent
    include FlexiAdmin::Components::Helpers::ResourceHelper

    renders_one :fields

    attr_reader :resource, :url, :css_class, :method, :html_options_except_data, :merged_data

    # dblclick_edit_path: the edit path of a locked form that opens on a double-click (FormMixin).
    def initialize(resource, url:, css_class:, method: :post, dblclick_edit_path: nil, **html_options)
      @resource = resource
      @url = url
      @css_class = css_class
      @method = method
      @dblclick_edit_path = dblclick_edit_path
      data = html_options[:data] || {}
      @merged_data = merge_data_keys(data)
      @html_options_except_data = html_options.except(:data)
    end

    # Same value as before ("user_1"), but from frame_id: #identifier may be a model column.
    def form_id
      resource.try(:frame_id) || "form"
    end

    def merge_data_keys(data)
      controllers = [data[:controller].presence, "form-validation", "add-row"].compact
      merged = data.merge(controller: controllers.join(" "))
      return merged if @dblclick_edit_path.blank?

      merged.merge(controller: [*controllers, "dblclick-edit"].join(" "), "dblclick-edit-path-value": @dblclick_edit_path)
    end
  end
end

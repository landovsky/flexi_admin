# frozen_string_literal: true

module FlexiAdmin::Components::Resource
  class FilterComponent < FlexiAdmin::Components::BaseComponent
    include FlexiAdmin::Components::Helpers::ResourceHelper

    attr_reader :filter_options, :filters, :params, :search_field, :field_labels

    def initialize(filter_options:, filters: true, params: {}, search_field: nil, field_labels: {})
      @filter_options = filter_options
      @filters = filters
      @search_field = search_field
      @field_labels = field_labels.with_indifferent_access
      # tech-debt: handle params conversion
      if params.respond_to?(:to_unsafe_h)
        @params = params.to_unsafe_h.with_indifferent_access
      elsif params.respond_to?(:to_h)
        @params = params.to_h.with_indifferent_access
      else
        @params = params.with_indifferent_access
      end
    end

    # ms after the last keystroke in the search field before the list filters (0 = only on blur / Enter)
    def live_search_delay
      FlexiAdmin::Config.configuration.live_search_delay.to_i
    end

    def filter_configs
      return [] unless filters && filter_options.present?

      filter_options.map do |filter_name, options|
        opts, multiple = if options.is_a?(Hash)
                           [options[:options], options[:multiple]]
                         else
                           [options, false]
                         end
        opts = opts.map do |opt|
          if opt.is_a?(Array)
            { label: opt[1], value: opt[0] }
          else
            { label: opt.to_s.humanize, value: opt }
          end
        end
        {
          name: filter_name,
          label: filter_name.to_s.humanize,
          options: opts,
          multiple: multiple,
          current_value: params[filter_name],
          dropdown_id: "dropdown-#{filter_name}"
        }
      end
    end
  end
end

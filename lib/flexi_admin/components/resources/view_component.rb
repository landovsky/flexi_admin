# frozen_string_literal: true

module FlexiAdmin::Components::Resources
  class ViewComponent < FlexiAdmin::Components::BaseComponent
    attr_reader :context, :title

    renders_one :actions
    renders_one :views

    def initialize(context)
      @context = context
      @title = context.options[:title]
    end

    # Tells fetchTurboContent (utils.js) whether to write sort / page into the browser URL;
    # nil (attribute left out) unless the host opted in with config.list_url_state.
    def url_state
      FlexiAdmin::Config.configuration.list_url_state
    end
  end
end

# frozen_string_literal: true

module FlexiAdmin::Components::Resource
  class ViewComponent < FlexiAdmin::Components::BaseComponent
    include FlexiAdmin::Components::Helpers::ResourceHelper
    include FlexiAdmin::Components::Helpers::ActionHelper

    attr_reader :context, :resource, :disable_buttons, :disabled_message, :delete_confirm_message, :hide_buttons

    renders_one :form
    renders_one :actions

    # disable_buttons: greys out edit and delete (with disabled_message as a tooltip).
    # hide_buttons: leaves them out: true for both, or :edit / :delete / [:edit, :delete].
    #
    #   render FlexiAdmin::Components::Resource::ViewComponent.new(context, hide_buttons: :delete)
    def initialize(context, disable_buttons: nil, disabled_message: nil, delete_confirm_message: nil, hide_buttons: nil)
      @context = context
      @resource = context.resource
      @disable_buttons = disable_buttons
      @disabled_message = disabled_message
      @delete_confirm_message = delete_confirm_message
      @hide_buttons = hide_buttons
    end

    def show_button?(name)
      return !hide_buttons if [true, false, nil].include?(hide_buttons)

      Array(hide_buttons).map(&:to_sym).exclude?(name)
    end

    def divider
      content_tag :div, "", class: "dropdown-divider"
    end

    def title
      resource.title
    rescue NoMethodError
      "#{resource.class.name}: title method not implemented"
    end
  end
end

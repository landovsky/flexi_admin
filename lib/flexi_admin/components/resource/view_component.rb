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

    # The form slot, rendered with this page's Edit button rules (EditButtonContext), so a locked
    # form draws its Edit button at the bottom the way this page would draw the top-right one.
    def rendered_form
      return @rendered_form if defined?(@rendered_form)

      @rendered_form = EditButtonContext.with(edit_button_context) { form.to_s }
    end

    # The top-right pencil: with config.edit_button_position = :bottom left out when the form drew
    # its own at the bottom, kept when it did not (a form without #submit). Always there with :both.
    def top_edit_button?
      return false unless show_button?(:edit)
      return true unless FlexiAdmin::Config.configuration.edit_button_position == :bottom

      rendered_form
      !edit_button_context.drawn?
    end

    # Tells that a double-click on the form opens it too (config.dblclick_to_edit). A greyed-out
    # button has its own tooltip (disabled_message), and double-click does nothing then.
    def edit_button_title
      return if disable_buttons || !FlexiAdmin::Config.configuration.dblclick_to_edit

      I18n.t('flexi_admin.form.edit_dblclick_hint', default: 'Upravit (nebo dvojklik na formulář)')
    end

    def divider
      content_tag :div, "", class: "dropdown-divider"
    end

    def title
      resource.title
    rescue NoMethodError
      "#{resource.class.name}: title method not implemented"
    end

    private

    def edit_button_context
      @edit_button_context ||= EditButtonContext.new(hidden: !show_button?(:edit), disabled: disable_buttons.present?,
                                                     message: disabled_message)
    end
  end
end

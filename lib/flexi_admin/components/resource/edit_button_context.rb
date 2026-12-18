# frozen_string_literal: true

module FlexiAdmin::Components::Resource
  # What a show page (Resource::ViewComponent) knows about its Edit button (hidden with
  # hide_buttons: :edit, greyed out with disable_buttons + disabled_message), handed to the form it
  # renders in its form slot, so the Edit button the form draws at its bottom (FormMixin#edit_button,
  # drawn by #submit on a locked form) follows the same rules as the page's top-right pencil.
  #
  # The form reports back whether it drew one (#drawn!), so with config.edit_button_position = :bottom
  # the page leaves its top-right pencil out only when the form really has its own: a page whose form
  # never calls #submit keeps the pencil.
  #
  # Only the form slot is covered. A page that renders its form elsewhere (after the component, in a
  # tab) gets a plain bottom button: if the record must not be edited there, override
  # #edit_button_permitted? in that form component.
  #
  # Set only while the page renders its form slot. A form rendered on its own (the turbo stream after
  # Zrušit / Uložit) sees no page and shows a plain, enabled Edit button, which is right: the user
  # only got the form unlocked through an enabled Edit button in the first place.
  class EditButtonContext
    KEY = :flexi_admin_edit_button_context

    attr_reader :disabled, :message

    def initialize(hidden: false, disabled: false, message: nil)
      @hidden = hidden
      @disabled = disabled
      @message = message
      @drawn = false
    end

    def hidden? = @hidden
    def drawn? = @drawn
    def drawn! = (@drawn = true)

    def self.current
      ActiveSupport::IsolatedExecutionState[KEY]
    end

    def self.with(context)
      previous = current
      ActiveSupport::IsolatedExecutionState[KEY] = context
      yield
    ensure
      ActiveSupport::IsolatedExecutionState[KEY] = previous
    end
  end
end

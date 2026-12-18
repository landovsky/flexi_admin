# frozen_string_literal: true

module Admin
  module User
    module BulkAction
      # Mock modal for `modal(context, disabled: true)`: a dialog the selection blocks (read-only form,
      # Spustit disabled) that the user must still be able to cancel.
      class BlockedDemoModalComponent < FlexiAdmin::Components::Resources::BulkAction::ModalComponent
        self.class_name = "Admin::User"

        button "Test blokace", icon: "slash-circle"
        title "Zablokovaná akce"

        def self.path
          "/admin/users/bulk_action"
        end
      end
    end
  end
end

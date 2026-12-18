# frozen_string_literal: true

module Admin
  module Project
    module Show
      # Long on purpose: one row per field type, so the double-click is tried on each.
      class EditFormComponent < FlexiAdmin::Components::Resource::FormComponent
        alias project resource

        def status_options
          ::Project::STATUSES
        end
      end
    end
  end
end

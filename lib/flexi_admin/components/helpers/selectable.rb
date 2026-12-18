# frozen_string_literal: true

# Checkbox column of a list / grid view: `- selectable` turns it on, `- selectable false` off.
# The list view shows it unless told otherwise (bulk actions read the selection); the grid view
# shows it only after `selectable`.
module FlexiAdmin::Components::Helpers::Selectable
  def selectable(enabled = true)
    @is_selectable = enabled
  end

  def selectable?
    @is_selectable
  end
end

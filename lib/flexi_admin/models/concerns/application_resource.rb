# frozen_string_literal: true

module FlexiAdmin::Models::Concerns::ApplicationResource
  extend ActiveSupport::Concern
  include FlexiAdmin::Models::Concerns::Parentable

  class_methods do
    def fa_allowed_scopes
      []
    end
  end

  # Turbo-frame id of the record ("user_1"); the form's frame is form_id ("user_1_form").
  # Neither goes through #identifier, which a model column of that name must be free to answer.
  def frame_id
    "#{self.class.name.underscore}_#{id}"
  end

  def form_id
    "#{frame_id}_form"
  end

  # The model's own identifier column if it has one (it used to be shadowed by this concern),
  # otherwise frame_id, as before.
  def identifier
    return self[:identifier] if respond_to?(:has_attribute?) && has_attribute?(:identifier)

    frame_id
  end

  def gid_param
    gid = to_gid

    URI.encode_www_form_component(gid)
  end

  def raw(attribute)
    read_attribute_before_type_cast(attribute)
  end
end

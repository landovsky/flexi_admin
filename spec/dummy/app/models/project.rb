# frozen_string_literal: true

require 'global_id'

# Demo resource for double-click to edit (/admin/projects/:id): a long locked form with every field
# type. An archived project shows a greyed-out Edit button, so a double-click does nothing there.
class Project < ApplicationRecord
  include FlexiAdmin::Models::Concerns::ApplicationResource
  include GlobalID::Identification

  PRIORITIES = [%w[Nízká low], %w[Normální normal], %w[Vysoká high]].freeze
  STATUSES = %w[planned running done].freeze

  belongs_to :owner, class_name: 'User', optional: true

  validates :name, presence: true

  def title
    name
  end
end

# frozen_string_literal: true

module FlexiAdmin::Components::Resource
  class FormComponent < FlexiAdmin::Components::BaseComponent
    include FlexiAdmin::Components::Resource::FormMixin

    ResourceOrScopeNotDefinedError = Class.new(StandardError)

    attr_reader :resource

    # dblclick_edit: true / false overrides config.dblclick_to_edit for this form (nil = the config).
    def initialize(resource, disabled: true, dblclick_edit: nil)
      @resource = resource
      @disabled = disabled
      @dblclick_edit = dblclick_edit
    end

    def disabled
      if defined?(CanCan)
        raise ResourceOrScopeNotDefinedError, "Resource or scope is not defined" if resource.blank? && scope.blank?

        resource_to_check = resource.presence || self.class.class_name || scope.classify.constantize

        !helpers.current_ability&.can?(:update, resource_to_check) || @disabled
      else
        @disabled
      end
    rescue ResourceOrScopeNotDefinedError => e
      BugTracker.notify(e, scope: scope)

      # Let it pass, we need to fix missing scope or resource
      false
    end

    private

    # The bottom Edit button only for a user who may update the record; without the right, the
    # unlocked form would come back locked anyway (see #disabled).
    def edit_button_permitted?
      return true unless defined?(CanCan)

      helpers.current_ability&.can?(:update, resource) || false
    end
  end
end

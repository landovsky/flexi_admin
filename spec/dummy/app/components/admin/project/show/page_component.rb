# frozen_string_literal: true

module Admin
  module Project
    module Show
      class PageComponent < FlexiAdmin::Components::Resource::ShowPageComponent
        alias project resource
      end
    end
  end
end

# frozen_string_literal: true

FlexiAdmin::Config.configure do |config|
  config.namespace = 'admin'
  config.module_namespace = 'Admin'
  # Double-click a locked form to edit it (demo: /admin/projects)
  config.dblclick_to_edit = true
end

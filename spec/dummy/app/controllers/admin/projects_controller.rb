# frozen_string_literal: true

module Admin
  # Demo for double-click to edit: show / edit / update come from the gem's ResourcesController.
  class ProjectsController < ::ApplicationController
    include FlexiAdmin::Controllers::ResourcesController

    def index
      project = ::Project.first
      return redirect_to(admin_project_path(project)) if project

      render plain: 'No project yet: bin/rails db:seed'
    end

    private

    def resource_class
      ::Project
    end

    def resource_params
      params.require(:project).permit(:name, :code, :website, :budget, :team_size, :starts_on, :deadline_at,
                                      :summary, :description, :active, :priority, :status, :owner_id)
    end
  end
end

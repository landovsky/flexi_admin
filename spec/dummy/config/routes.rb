# frozen_string_literal: true

Rails.application.routes.draw do
  # Include FlexiAdmin routes (modals, etc.)
  extend FlexiAdmin::Routes

  # Define admin routes
  namespace :admin do
    resources :projects, concerns: :resourceful
    resources :users, concerns: :resourceful do
      resources :comments
    end
    # Test pages for component testing
    get 'test/autocomplete', to: 'test#autocomplete', as: :test_autocomplete
    post 'test/autocomplete_submit', to: 'test#autocomplete_submit', as: :test_autocomplete_submit
    get 'test/embedded_list', to: 'test#embedded_list', as: :test_embedded_list
    get 'test/form_fields', to: 'test#form_fields', as: :test_form_fields
    post 'test/form_fields_submit', to: 'test#form_fields_submit', as: :test_form_fields_submit
    get 'test/submit_button', to: 'test#submit_button', as: :test_submit_button
    post 'test/submit_button_submit', to: 'test#submit_button_submit', as: :test_submit_button_submit
    post 'test/flip_role/:id', to: 'test#flip_role', as: :test_flip_role
  end

  # Ignore favicon requests from Chrome
  get '/favicon.ico', to: proc { [204, {}, []] }

  # Root route for testing
  root to: redirect('/admin/users')
end

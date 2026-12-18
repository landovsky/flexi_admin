# frozen_string_literal: true

require 'rails_helper'

RSpec.describe FlexiAdmin::Components::Resource::ViewComponent, type: :component do
  let(:user) { create(:user, full_name: 'Jana Nová') }

  def render_show(**options)
    with_request_url("/admin/users/#{user.id}") do
      render_inline(described_class.new(FlexiAdmin::Models::Resources::Context.build(resource: user, scope: 'users'), **options))
    end
  end

  let(:edit_button) { '.actions .btn[data-controller="form"]' }
  let(:delete_button) { '.actions .btn[data-controller="delete"]' }

  context 'a host that changes nothing' do
    it 'still shows edit and delete' do
      render_show

      expect(page).to have_css(edit_button)
      expect(page).to have_css(delete_button)
    end
  end

  context 'a record that is never deleted (siposervis members)' do
    it 'drops only the delete button with hide_buttons: :delete and keeps edit' do
      render_show(hide_buttons: :delete)

      expect(page).to have_css(edit_button)
      expect(page).not_to have_css(delete_button)
    end
  end

  context 'a read-only record' do
    it 'drops both with hide_buttons: true, rather than greying them out like disable_buttons' do
      render_show(hide_buttons: true)

      expect(page).not_to have_css(edit_button)
      expect(page).not_to have_css(delete_button)
      expect(page).not_to have_css('.actions .btn-group')
    end

    it 'takes a list of buttons as well' do
      render_show(hide_buttons: %i[edit delete])

      expect(page).not_to have_css(edit_button)
      expect(page).not_to have_css(delete_button)
    end
  end
end

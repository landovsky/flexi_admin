# frozen_string_literal: true

require 'rails_helper'

# `modal(context, disabled: true)` is how a host says "this selection can't run the action". It used
# to disable one <fieldset> around the body *and* the footer, so Zrušit went dead with Spustit and the
# blocked dialog could only be left with the × or Esc.
RSpec.describe FlexiAdmin::Components::Resources::BulkAction::ModalComponent, type: :component do
  let(:context) { build_context(resources: [], scope: 'users') }

  context 'a dialog the host blocked with modal(context, disabled: true)' do
    before { render_inline(Admin::User::BulkAction::BlockedDemoModalComponent.new(context)) }

    it 'disables Spustit, so the blocked action cannot be started' do
      expect(page).to have_button('Spustit', disabled: true)
      expect(page.find('button[type=submit]')['aria-disabled']).to eq('true')
    end

    it 'keeps the form fields read-only, as before' do
      expect(page).to have_css('fieldset.modal-fieldset[disabled] input#blocked_note')
    end

    it 'leaves Zrušit outside the disabled fieldset, so the user can still back out' do
      expect(page).to have_button('Zrušit', disabled: false)
      expect(page).to have_no_css('fieldset[disabled] .modal-footer')
      expect(page).to have_css('.modal-footer button[data-bs-dismiss="modal"]', text: 'Zrušit')
    end
  end

  context 'an ordinary dialog (no disabled: option), which every existing host renders' do
    before { render_inline(Admin::User::BulkAction::SubmitDemoModalComponent.new(context)) }

    it 'leaves Spustit and the form enabled, so the API stays backward compatible' do
      expect(page).to have_button('Spustit', disabled: false)
      expect(page.find('button[type=submit]')['aria-disabled']).to be_nil
      expect(page).to have_no_css('fieldset[disabled]')
    end
  end
end

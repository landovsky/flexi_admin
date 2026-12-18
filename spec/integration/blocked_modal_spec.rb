# frozen_string_literal: true

require 'rails_helper'

# A host blocks a bulk action for the current selection with `modal(context, disabled: true)`
# (siposervis: "Stáhnout vše" with statements of two SVJ ticked). The dialog explains why; the user
# reads it and leaves. Exercised on Uživatelé → Akce → Test blokace.
RSpec.describe 'Bulk-action modal blocked with disabled: true', type: :feature, js: true do
  before do
    create_list(:user, 2)
    visit '/admin/users'
    within('.dropdown') do
      click_button 'Akce'
      click_button 'Test blokace'
    end
    expect(page).to have_css('.modal.show [data-testid=blocked-warning]')
    # Bootstrap ignores a dismiss while the modal is still fading in; a person can't click that fast.
    Timeout.timeout(Capybara.default_max_wait_time) do
      sleep 0.05 until page.evaluate_script(
        "!window.bootstrap.Modal.getInstance(document.querySelector('.modal.show'))._isTransitioning"
      )
    end
  end

  it 'keeps Spustit disabled, so the blocked action cannot run' do
    expect(page).to have_button('Spustit', disabled: true)
  end

  it 'closes on Zrušit, because a blocked dialog must still be cancellable' do
    within('.modal.show') do
      expect(page).to have_button('Zrušit', disabled: false)
      click_button 'Zrušit'
    end

    expect(page).to have_no_css('.modal.show')
  end

  it 'closes on the × as well' do
    find('.modal.show .btn-close').click

    expect(page).to have_no_css('.modal.show')
  end
end

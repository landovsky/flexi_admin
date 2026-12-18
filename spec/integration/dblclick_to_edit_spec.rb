# frozen_string_literal: true

require 'rails_helper'

# Double-click to edit (config.dblclick_to_edit, dblclick_edit_controller.js): on a long locked form
# the Edit button can be out of sight, so a double-click on a field opens the whole form and puts the
# cursor in that field. Every field of a locked form is disabled, and browsers send no dblclick from
# a disabled control, so the controller counts pointerdowns; these specs double-click real controls.
RSpec.describe 'Double-click to edit a locked form', type: :feature, js: true do
  let(:project) { create(:project) }

  around do |example|
    previous = FlexiAdmin::Config.configuration.dblclick_to_edit
    FlexiAdmin::Config.configuration.dblclick_to_edit = true
    example.run
  ensure
    FlexiAdmin::Config.configuration.dblclick_to_edit = previous
  end

  def row(key)
    find(".form-row[data-fa-field=\"#{key}\"]")
  end

  def expect_form_open
    expect(page).to have_button('Uložit')
    expect(page).to have_field('project[name]', disabled: false)
  end

  def expect_form_locked
    sleep 0.6 # longer than a double-click plus the edit request; nothing may arrive
    expect(page).to have_no_button('Uložit')
    expect(page).to have_field('project[name]', disabled: true)
  end

  context 'the field the user double-clicked is where they want to type' do
    before { visit "/admin/projects/#{project.id}" }

    it 'opens the form and puts the caret in a text field' do
      find_field('project[name]', disabled: true).double_click

      expect_form_open
      expect(page).to have_css('input[name="project[name]"]:focus')
    end

    it 'focuses a number field (no caret API there, focus is enough)' do
      find_field('project[team_size]', disabled: true).double_click

      expect_form_open
      expect(page).to have_css('input[name="project[team_size]"]:focus')
    end

    it 'focuses a select without opening it' do
      find_field('project[priority]', disabled: true).double_click

      expect_form_open
      expect(page).to have_css('select[name="project[priority]"]:focus')
    end

    # text_area_field does not render disabled in a locked form (a separate gem bug), so this one
    # gets a native dblclick as well as the pointerdowns; it must open the form all the same.
    it 'focuses a textarea' do
      find('textarea[name="project[summary]"]').double_click

      expect_form_open
      expect(page).to have_css('textarea[name="project[summary]"]:focus')
    end
  end

  context 'controls a click would change: the double-click must not change them' do
    before { visit "/admin/projects/#{project.id}" }

    it 'focuses the checkbox and leaves it ticked as it was' do
      find('input[type="checkbox"][name="project[active]"]', visible: :all).double_click

      expect_form_open
      expect(page).to have_css('input[type="checkbox"][name="project[active]"]:focus:checked')
    end

    it 'focuses the selected option of a button select, not another option' do
      row('project[status]').find('button[disabled]').double_click

      expect_form_open
      expect(page).to have_css('.button-select button.selected[data-value="running"]:focus')
    end
  end

  context 'locked rows that hold no input at all (found again by their row key)' do
    before { visit "/admin/projects/#{project.id}" }

    it 'rich text: the locked text is plain HTML; the editor gets focus' do
      row('project[description]').find('.trix-container').double_click

      expect_form_open
      expect(page).to have_css('trix-editor:focus')
    end

    it 'autocomplete: the locked value is a link, so the label is double-clicked; its input gets focus' do
      row('Vlastník (autocomplete, odkaz)').find('label').double_click

      expect_form_open
      expect(page).to have_css('.autocomplete input[type="text"]:focus')
    end
  end

  context 'a field that stays disabled while editing (computed, never typed into)' do
    before { visit "/admin/projects/#{project.id}" }

    it 'still opens the form, and focuses nothing rather than a neighbour' do
      find_field('project[code]', disabled: true).double_click

      expect_form_open
      expect(page).to have_field('project[code]', disabled: true)
      expect(page.evaluate_script('document.activeElement.tagName')).to eq('BODY')
    end
  end

  context 'the double-click does only what the Edit button may do' do
    it 'does nothing when the Edit button is greyed out (archived project, disable_buttons)' do
      visit "/admin/projects/#{create(:project, :archived).id}"

      find_field('project[name]', disabled: true).double_click

      expect_form_locked
    end

    # A form outside the page slot (hriste's order form in a tab) cannot see disable_buttons, so it
    # still renders the hook; only the controller's own check of the page keeps it locked. With
    # :top there is no bottom button (which outside the slot would be enabled, see #57 /
    # edit_button_permitted?), so the greyed-out pencil is the page's only Edit button.
    it 'does nothing for a form outside the page slot when the only Edit button is greyed out' do
      previous = FlexiAdmin::Config.configuration.edit_button_position
      FlexiAdmin::Config.configuration.edit_button_position = :top
      visit "/admin/projects/#{create(:project, :archived).id}?form_outside_slot=1"
      expect(page).to have_css('form[data-controller~="dblclick-edit"]')
      expect(page).to have_no_css('form[data-fa-dblclick-edit-ready]')

      find_field('project[name]', disabled: true).double_click

      expect_form_locked
    ensure
      FlexiAdmin::Config.configuration.edit_button_position = previous
    end

    it 'does nothing when the host has not opted in (config.dblclick_to_edit off)' do
      FlexiAdmin::Config.configuration.dblclick_to_edit = false
      visit "/admin/projects/#{project.id}"

      expect(page).to have_no_css('form[data-controller~="dblclick-edit"]')
      find_field('project[name]', disabled: true).double_click

      expect_form_locked
    end

    it 'shows the hover hint only where a double-click works' do
      visit "/admin/projects/#{project.id}"
      expect(page).to have_css('form[data-fa-dblclick-edit-ready]')

      visit "/admin/projects/#{create(:project, :archived).id}"
      expect(page).to have_no_css('form[data-controller~="dblclick-edit"]')
      expect(page).to have_no_css('form[data-fa-dblclick-edit-ready]')
    end
  end

  context 'the Edit button sits only at the bottom of the form (config.edit_button_position = :bottom)' do
    around do |example|
      previous = FlexiAdmin::Config.configuration.edit_button_position
      FlexiAdmin::Config.configuration.edit_button_position = :bottom
      example.run
    ensure
      FlexiAdmin::Config.configuration.edit_button_position = previous
    end

    it 'finds that button and opens the form the same way' do
      visit "/admin/projects/#{project.id}"
      expect(page).to have_no_css('.actions [data-action="click->form#enable"]')

      find_field('project[team_size]', disabled: true).double_click

      expect_form_open
      expect(page).to have_css('input[name="project[team_size]"]:focus')
    end
  end

  context 'gestures that are not a double-click on a field' do
    before { visit "/admin/projects/#{project.id}" }

    it 'a single click leaves the form locked' do
      find_field('project[name]', disabled: true).click

      expect_form_locked
    end

    it 'a double-click on the copy button copies and leaves the form locked' do
      wrapper = row('project[name]').find('.copy-field-wrapper')
      wrapper.hover
      wrapper.find('.copy-field-btn').double_click

      expect_form_locked
    end

    it 'two clicks on two different fields are not a double-click' do
      find_field('project[name]', disabled: true).click
      find_field('project[team_size]', disabled: true).click

      expect_form_locked
    end
  end

  context 'after the double-click the form is the usual edit form' do
    before { visit "/admin/projects/#{project.id}" }

    it 'saves like a form opened by the Edit button' do
      find_field('project[name]', disabled: true).double_click
      expect_form_open

      fill_in 'project[name]', with: 'Hřiště Petřín'
      click_button 'Uložit'

      expect(page).to have_field('project[name]', disabled: true, with: 'Hřiště Petřín')
      expect(project.reload.name).to eq('Hřiště Petřín')
    end
  end
end

# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Copy to Clipboard for Disabled Fields', type: :feature, js: true do
  before do
    create(:user, :balicka)
  end

  describe 'DOM structure in disabled mode' do
    before { visit '/admin/test/form_fields?disabled=true' }

    it 'adds copy button to disabled text field' do
      within('[data-testid="text-basic"]') do
        wrapper = find('.copy-field-wrapper')
        expect(wrapper['data-controller']).to eq('copy-to-clipboard')

        input = wrapper.find('input[type="text"]')
        expect(input[:disabled]).to eq('true')

        btn = wrapper.find('.copy-field-btn', visible: :all)
        expect(btn['data-action']).to eq('click->copy-to-clipboard#copy')

        icon = btn.find('i', visible: :all)
        expect(icon[:class]).to include('bi-clipboard')
      end
    end

    it 'adds copy button to disabled number field' do
      within('[data-testid="number-basic"]') do
        expect(page).to have_css('.copy-field-wrapper[data-controller="copy-to-clipboard"]')
        expect(page).to have_css('.copy-field-btn', visible: :all)
      end
    end

    it 'adds copy button to disabled date field' do
      within('[data-testid="date-basic"]') do
        expect(page).to have_css('.copy-field-wrapper[data-controller="copy-to-clipboard"]')
        expect(page).to have_css('.copy-field-btn', visible: :all)
      end
    end

    it 'adds copy button to disabled datetime field' do
      within('[data-testid="datetime-basic"]') do
        expect(page).to have_css('.copy-field-wrapper[data-controller="copy-to-clipboard"]')
        expect(page).to have_css('.copy-field-btn', visible: :all)
      end
    end
  end

  describe 'no copy button in edit mode' do
    before { visit '/admin/test/form_fields' }

    it 'does not add copy wrapper to enabled text fields' do
      within('[data-testid="text-basic"]') do
        expect(page).not_to have_css('.copy-field-wrapper')
        expect(page).not_to have_css('.copy-field-btn', visible: :all)
      end
    end

    it 'does not add copy wrapper to individually disabled fields' do
      within('[data-testid="text-disabled"]') do
        input = find('input[type="text"]')
        expect(input[:disabled]).to eq('true')

        expect(page).not_to have_css('.copy-field-wrapper')
        expect(page).not_to have_css('.copy-field-btn', visible: :all)
      end
    end
  end

  describe 'copy button visibility' do
    before { visit '/admin/test/form_fields?disabled=true' }

    it 'copy button is hidden by default and visible on hover' do
      within('[data-testid="text-basic"]') do
        btn = find('.copy-field-btn', visible: :all)
        expect(btn.style('opacity')['opacity']).to eq('0')

        wrapper = find('.copy-field-wrapper')
        wrapper.hover

        expect(btn.style('opacity')['opacity']).to eq('1')
      end
    end
  end

  describe 'copy button on a form row with custom content (copy: "value")' do
    before { visit '/admin/test/form_fields' }

    it 'sits on the link row in an editable form and carries the value to copy' do
      within('[data-testid="row-copy-link"]') do
        wrapper = find('.copy-field-wrapper--inline')
        expect(wrapper['data-copy-to-clipboard-text-value']).to eq('HHFI2C01-0002-00')
        expect(wrapper).to have_link('HHFI2C01-0002-00')

        btn = wrapper.find('.copy-field-btn', visible: :all)
        expect(btn.style('opacity')['opacity']).to eq('0')
        wrapper.hover
        expect(btn.style('opacity')['opacity']).to eq('1')
      end
    end

    it 'follows the content on its line rather than floating over the row edge' do
      within('[data-testid="row-copy-link"]') do
        btn = find('.copy-field-btn', visible: :all)
        expect(btn.style('position')['position']).to eq('static')
      end
    end

    it 'is absent on a row that did not ask for it' do
      within('[data-testid="row-no-copy"]') do
        expect(page).not_to have_css('.copy-field-wrapper', visible: :all)
      end
    end
  end

  # Headless Chrome has no clipboard to read back, so capture what the controller hands to it.
  describe 'clicking the button (copy-to-clipboard Stimulus controller)' do
    def capture_clipboard
      page.execute_script(<<~JS)
        window.__copied = null;
        navigator.clipboard.writeText = (t) => { window.__copied = t; return Promise.resolve() };
      JS
    end

    def copied

      page.evaluate_script('window.__copied')

    end

    it 'copies the explicit value of a link row, then flashes the check icon' do
      visit '/admin/test/form_fields'
      capture_clipboard
      within('[data-testid="row-copy-link"]') do
        find('.copy-field-wrapper--inline').hover
        find('.copy-field-btn').click
        expect(page).to have_css('.copy-field-btn i.bi-check')
      end
      expect(copied).to eq('HHFI2C01-0002-00')
    end

    it 'still copies the input value of a disabled field in a locked form (unchanged)' do
      visit '/admin/test/form_fields?disabled=true'
      capture_clipboard
      within('[data-testid="text-basic"]') do
        find('.copy-field-wrapper').hover
        find('.copy-field-btn').click
        expect(page).to have_css('.copy-field-btn i.bi-check')
      end
      expect(copied).to be_present
      expect(copied).to eq(find('[data-testid="text-basic"] input', visible: :all).value)
    end
  end
end

# frozen_string_literal: true

require 'rails_helper'

# The filter bar's search field submits only on blur or Enter: typing "bali" leaves the list unchanged
# until the user tabbed away. Hosts can opt in to live search, which filters shortly after the last
# keystroke (config.live_search_delay).
RSpec.describe 'Live search in the filter bar', type: :feature, js: true do
  before do
    create(:user, :balicka)
    create(:user, :effenberger)
  end

  let(:search) { find('input[name="q"]') }

  def with_live_search_delay(ms)
    previous = FlexiAdmin::Config.configuration.live_search_delay
    FlexiAdmin::Config.configuration.live_search_delay = ms
    yield
  ensure
    FlexiAdmin::Config.configuration.live_search_delay = previous
  end

  context 'a host that does not configure it (the default)' do
    it 'waits for Enter, as before, so existing consumers see no change' do
      visit '/admin/users'
      search.send_keys('Bali')
      sleep 0.8

      expect(page).to have_content('Effenberger')

      search.send_keys(:enter)
      expect(page).to have_no_content('Effenberger')
    end
  end

  context 'a host that opted in (live_search_delay = 350)' do
    around { |example| with_live_search_delay(350) { example.run } }

    it 'filters the list a moment after the user stops typing, without Enter or leaving the field' do
      visit '/admin/users'
      expect(page).to have_content('Effenberger')

      search.send_keys('Bali')

      expect(page).to have_no_content('Effenberger')
      expect(page).to have_content('Balická')
      expect(page).to have_current_path(/q=Bali/)
    end

    it 'keeps the field focused with the caret at the end, so typing simply continues' do
      visit '/admin/users'
      search.send_keys('Bal')
      expect(page).to have_current_path(/q=Bal/)

      find('input[name="q"]').send_keys('i')

      expect(page).to have_current_path(/q=Bali\b/)
      expect(find('input[name="q"]').value).to eq('Bali')
      expect(page.evaluate_script('document.activeElement.name')).to eq('q')
    end

    context 'the user keeps typing while the search is still loading' do
      # The page re-renders with the submitted text and the old controller's pending debounce is
      # dropped with it, so keys typed during the request used to vanish.
      it 'keeps the keys typed meanwhile and searches again for the whole text' do
        visit '/admin/users'
        # hold the first fetch (the live search for "Bal") until the test releases it
        page.execute_script(<<~JS)
          const realFetch = window.fetch;
          let held = false;
          window.fetch = (...args) => {
            if (held) return realFetch(...args);
            held = true;
            return new Promise((resolve) => { window.releaseFetch = () => resolve(realFetch(...args)); });
          };
        JS
        search.send_keys('Bal')
        Timeout.timeout(3) { sleep 0.05 until page.evaluate_script('typeof window.releaseFetch === "function"') }

        search.send_keys('ick')
        page.execute_script('window.releaseFetch()') # answers before the debounce for "ick" fires

        expect(page).to have_current_path(/q=Balick/, wait: 5)
        expect(find('input[name="q"]').value).to eq('Balick')
      end
    end
  end
end

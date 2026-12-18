# frozen_string_literal: true

require 'rails_helper'

# Sorting and paging fetch the list as a turbo stream, so the address bar kept the unsorted first
# page: a reload, Back from a detail page or a shared link lost the order and the page the user was
# on. Hosts can opt in to having the list state follow in the URL (config.list_url_state).
RSpec.describe 'List sort and page state in the URL', type: :feature, js: true do
  # default order is full_name asc (Adam, Zora); sorting by email asc flips it (aa@ < zz@)
  before do
    create(:user, full_name: 'Adam', email: 'zz@example.com')
    create(:user, full_name: 'Zora', email: 'aa@example.com')
  end

  def with_list_url_state(mode)
    previous = FlexiAdmin::Config.configuration.instance_variable_get(:@list_url_state)
    FlexiAdmin::Config.configuration.list_url_state = mode
    yield
  ensure
    FlexiAdmin::Config.configuration.list_url_state = previous
  end

  def click_header(label)
    within('flexi-table') { find('[data-controller="sorting"]', text: label).find('a').click }
  end

  def expect_order(first, second)
    expect(page).to have_text(/#{first}.*#{second}/m)
  end

  context 'a host that does not configure it (the default)' do
    it 'sorts in place and leaves the URL alone, so existing consumers see no change' do
      visit '/admin/users'
      expect(page).to have_no_css('[data-fa-url-state]')

      click_header('Email')

      expect_order('Zora', 'Adam')
      expect(page).to have_current_path('/admin/users')
    end
  end

  context 'a host that opted in with :advance' do
    around { |example| with_list_url_state(:advance) { example.run } }

    it 'writes the sort into the URL, so a reload shows the same order' do
      visit '/admin/users'
      click_header('Email')

      expect(page).to have_current_path('/admin/users?fa_sort=email&fa_order=asc')
      page.refresh

      expect_order('Zora', 'Adam')
      expect(page).to have_css('[data-controller="sorting"] .bi-arrow-up-square-fill')
    end

    it 'makes each sort a history entry, so Back returns to the order before it' do
      visit '/admin/users'
      click_header('Email')
      expect(page).to have_current_path(/fa_sort=email/)

      page.go_back

      expect(page).to have_current_path('/admin/users')
      expect_order('Adam', 'Zora')
    end

    it 'keeps the order when the user comes Back from a detail page' do
      visit '/admin/users'
      click_header('Email')
      expect(page).to have_current_path(/fa_sort=email/)

      within('flexi-table') { click_link 'Adam' }
      expect(page).to have_no_css('flexi-table')
      page.go_back

      expect(page).to have_current_path('/admin/users?fa_sort=email&fa_order=asc')
      expect_order('Zora', 'Adam')
    end

    context 'a list longer than one page' do
      before { create_list(:user, 12) }

      it 'writes the page into the URL, so a shared link opens the same page' do
        visit '/admin/users'
        within('.pagination') { click_link '2' }

        expect(page).to have_current_path('/admin/users?fa_page=2')
        page.refresh

        expect(page).to have_css('.pagination .page-item.active', text: '2')
      end
    end
  end

  context 'a host that opted in with :replace' do
    around { |example| with_list_url_state(:replace) { example.run } }

    it 'rewrites the current entry instead of adding one, so Back leaves the list' do
      visit '/admin/users'
      entries = page.evaluate_script('history.length')

      click_header('Email')

      expect(page).to have_current_path('/admin/users?fa_sort=email&fa_order=asc')
      expect(page.evaluate_script('history.length')).to eq(entries)
    end
  end
end

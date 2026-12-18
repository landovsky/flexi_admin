# frozen_string_literal: true

require 'rails_helper'

RSpec.describe FlexiAdmin::Components::Resources::ListViewComponent, type: :component do
  # A host list view is a subclass whose template calls list_view with column/selectable calls in a
  # block; this builds one from a plain Ruby block so each example can declare its own columns.
  def render_list(resources: User.all, &dsl)
    # named, because ViewComponent derives template/i18n lookups from the class name
    klass = stub_const('SpecListViewComponent', Class.new(described_class) do
      define_method(:call) { list_view { instance_exec(&dsl) } }
      # #table passes `headers`, which has no reader and falls through to the controller's response
      # headers; a component test has no response, so give it the (unused) empty list it means.
      define_method(:headers) { [] }
    end)
    render_inline(klass.new(build_context(resources:, scope: 'users', view: 'list')))
  end

  before { create(:user, full_name: 'Jana Balická', role: 'admin') }

  context 'a column the host marks sortable: false (e.g. a computed value with no DB column)' do
    before do
      render_list do
        column :full_name, label: 'Jméno', sortable: true
        column :role, label: 'Role', sortable: false
      end
    end

    it 'draws no sort icon or link on it, so users are not offered a sort that cannot work' do
      role_header = page.find('flexi-table .row.fw-bold > div', text: 'Role')

      expect(role_header).not_to have_css('i.bi')
      expect(role_header).not_to have_css('a[data-action="sorting#sort"]')
    end

    it 'keeps the icon on columns declared sortable: true' do
      expect(page.find('flexi-table .row.fw-bold > div', text: 'Jméno')).to have_css('a[data-action="sorting#sort"] i.bi')
    end
  end

  context 'columns that do not mention sortable at all' do
    it 'stay unsortable, as before' do
      render_list { column :full_name, label: 'Jméno' }

      expect(page).not_to have_css('a[data-action="sorting#sort"]')
    end
  end

  context 'columns sortable by another attribute (sortable: :sort_key)' do
    it 'still sort, so only an explicit false switches sorting off' do
      render_list { column :full_name, label: 'Jméno', sortable: :email }

      expect(page).to have_css('a[data-action="sorting#sort"]')
    end
  end

  context 'a search or filter that matches nothing' do
    before { render_list(resources: User.none) { column :full_name, label: 'Jméno' } }

    it 'says so under the header instead of leaving a bare header row that looks like a broken page' do
      expect(page).to have_css('flexi-table .fa-list-empty', text: 'Žádné záznamy')
    end

    it 'is not counted as a data row by hosts that count rows by their classes (hriste)' do
      expect(page).not_to have_css('flexi-table .row.border-top')
    end
  end

  context 'a list with rows' do
    it 'shows no empty-state row' do
      render_list { column :full_name, label: 'Jméno' }

      expect(page).not_to have_css('.fa-list-empty')
    end
  end

  context 'the checkbox column' do
    let(:checkbox) { 'flexi-table .bulk-action-checkbox input[type="checkbox"]' }

    it 'is on by default, so lists whose bulk actions read the selection keep working unchanged' do
      render_list { column :full_name, label: 'Jméno' }

      expect(page).to have_css(checkbox, count: 2) # select-all + one row
    end

    it 'stays on with an explicit `selectable`' do
      render_list do
        selectable
        column :full_name, label: 'Jméno'
      end

      expect(page).to have_css(checkbox, count: 2)
    end

    it 'goes away with `selectable false`, for lists that have no bulk actions to select for' do
      render_list do
        selectable false
        column :full_name, label: 'Jméno'
      end

      expect(page).not_to have_css(checkbox)
      expect(page).to have_css('flexi-table', text: 'Jana Balická')
    end
  end
end

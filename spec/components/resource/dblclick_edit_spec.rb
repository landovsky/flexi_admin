# frozen_string_literal: true

require 'rails_helper'

# Tomas: "Instead of trying to find the edit button (below fold for long forms) it would be nice to
# activate edit mode with double click on a field." The browser part lives in
# dblclick_edit_controller.js (spec/integration/dblclick_to_edit_spec.rb); here: which forms get the
# controller, and the row keys it finds a field by once the form has been swapped for the open one.
RSpec.describe 'Double-click to edit: what a form renders', type: :component do
  let(:user) { create(:user, full_name: 'Jana Nová') }
  let(:dblclick_form) { 'form[data-controller~="dblclick-edit"]' }

  let(:form_class) do
    Class.new(FlexiAdmin::Components::Resource::FormComponent) do
      def self.name = 'DblclickEditFormComponent'

      def call
        form(url: resource.persisted? ? resource_path(resource) : resources_path, method: :patch) do
          safe_join([
                      text_field('user[full_name]', label: 'Jméno', value: -> { resource.full_name }),
                      html_field('user[bio]', label: 'Životopis', value: '<div>Text</div>'),
                      custom_field(FlexiAdmin::Components::Resource::AutocompleteComponent.new(
                                     (resource if resource.persisted?), scope: ::User, fields: [:full_name], name: 'user[boss_id]', target_controller: 'users', disabled:
                                   ), label: 'Nadřízený'),
                      field('user[website]', label: 'Web') { 'https://example.com' },
                      submit
                    ])
        end
      end
    end
  end

  def render_form(resource = user, **options)
    with_request_url("/admin/users/#{user.id}") { render_inline(form_class.new(resource, **options)) }
  end

  around do |example|
    previous = FlexiAdmin::Config.configuration.dblclick_to_edit
    FlexiAdmin::Config.configuration.dblclick_to_edit = true
    example.run
  ensure
    FlexiAdmin::Config.configuration.dblclick_to_edit = previous
  end

  context 'a locked form of a saved record, host opted in' do
    it 'gets the controller and the edit path it finds the Edit button by' do
      render_form

      expect(page).to have_css("#{dblclick_form}[data-dblclick-edit-path-value='/admin/users/#{user.id}/edit']")
    end

    it 'keeps the controllers every form has' do
      render_form

      expect(page.find('form')['data-controller'].split).to include('form-validation', 'add-row', 'dblclick-edit')
    end

    it 'says so on the bottom Edit button, the only hint a keyboard or a curious mouse finds' do
      render_form

      expect(page).to have_css('button[data-testid="fa-edit-button"][title="Upravit (nebo dvojklik na formulář)"]')
    end
  end

  context 'forms a double-click must not open' do
    it 'an open form: it is already editable' do
      render_form(disabled: false)

      expect(page).to have_no_css(dblclick_form)
    end

    it 'an unsaved record: there is no edit path to fetch' do
      render_form(::User.new(full_name: 'Nový', email: 'novy@example.com'))

      expect(page).to have_no_css(dblclick_form)
    end

    it 'a host that has not opted in (it takes over the double-click that selects a word)' do
      FlexiAdmin::Config.configuration.dblclick_to_edit = false
      render_form

      expect(page).to have_no_css(dblclick_form)
      expect(page).to have_no_css('button[data-testid="fa-edit-button"][title]')
    end

    # siposervis test drive: an organisation whose page greys out its buttons still carried the hook.
    # Harmless (the controller finds no usable button) but dead markup, so the slot form leaves it out.
    it 'a form in a show page that greys out its Edit button (disable_buttons)' do
      context = FlexiAdmin::Components::Resource::EditButtonContext.new(disabled: true, message: 'Archivováno')
      FlexiAdmin::Components::Resource::EditButtonContext.with(context) { render_form }

      expect(page).to have_no_css(dblclick_form)
    end

    it 'a form in a show page that hides its Edit button (hide_buttons: :edit)' do
      context = FlexiAdmin::Components::Resource::EditButtonContext.new(hidden: true)
      FlexiAdmin::Components::Resource::EditButtonContext.with(context) { render_form }

      expect(page).to have_no_css(dblclick_form)
    end

    it 'one form a host opts out (dblclick_edit: false), while the rest of the app has it' do
      render_form(dblclick_edit: false)

      expect(page).to have_no_css(dblclick_form)
    end

    it 'one form a host opts in (dblclick_edit: true), while the app default is off' do
      FlexiAdmin::Config.configuration.dblclick_to_edit = false
      render_form(dblclick_edit: true)

      expect(page).to have_css(dblclick_form)
    end
  end

  # The open form is new DOM. A field whose locked version has no named input (rich text renders
  # HTML, an autocomplete a link) is found again by its row's data-fa-field.
  context 'row keys the field is found again by after the swap' do
    it 'a plain field: its name' do
      render_form

      expect(page).to have_css('.form-row[data-fa-field="user[full_name]"]')
    end

    it 'rich text, which is plain HTML while locked: its attribute name' do
      render_form

      expect(page).to have_css('.form-row[data-fa-field="user[bio]"] .trix-container')
    end

    it 'a custom field has no attribute name: its label' do
      render_form

      expect(page).to have_css('.form-row[data-fa-field="Nadřízený"] .autocomplete')
    end

    it 'a field block: its name' do
      render_form

      expect(page).to have_css('.form-row[data-fa-field="user[website]"]', text: 'https://example.com')
    end

    it 'the same keys in the open form, so the locked row and the open row match' do
      render_form(disabled: false)

      expect(page).to have_css('.form-row[data-fa-field="user[full_name]"]')
      expect(page).to have_css('.form-row[data-fa-field="user[bio]"] trix-editor', visible: :all)
      expect(page).to have_css('.form-row[data-fa-field="Nadřízený"]')
    end
  end
end

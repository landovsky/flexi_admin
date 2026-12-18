# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'FormMixin#password_field', type: :component do
  let(:component_class) do
    Class.new(FlexiAdmin::Components::Resource::FormComponent) do
      attr_accessor :body

      def self.name
        'PasswordFieldComponent'
      end

      def call
        instance_exec(&body)
      end
    end
  end

  # A user who just failed to save still carries the typed password on its virtual attribute.
  let(:user) do
    create(:user).tap { |u| u.define_singleton_method(:password) { 'hunter2' } }
  end

  def render_body(resource: user, disabled: false, &body)
    component = component_class.new(resource, disabled:)
    component.body = body
    render_inline(component)
  end

  context 'a host form asks for a password (user create / change password)' do
    before { render_body { password_field :password, label: 'Heslo', required: true } }

    it 'renders a masked input in a labelled form row, like every other field' do
      expect(page).to have_css('.form-row label', text: 'Heslo *')
      expect(page).to have_css('.form-row .field-wrapper input.form-control[type="password"][name="password"][required]')
    end

    it 'never writes the password back into the page, not even the one kept after a failed save' do
      expect(page.find('input[type="password"]')[:value]).to be_nil
      expect(page.native.to_html).not_to include('hunter2')
    end

    it 'asks the browser for a new password instead of autofilling the saved one' do
      expect(page).to have_css('input[type="password"][autocomplete="new-password"]')
    end
  end

  context 'a sign-in style field' do
    it 'lets the host choose the autocomplete hint' do
      render_body { password_field :password, label: 'Heslo', autocomplete: 'current-password' }

      expect(page).to have_css('input[type="password"][autocomplete="current-password"]')
    end
  end

  context 'the form is locked (read-only show page)' do
    it 'offers no copy button, since there is never a value to copy' do
      render_body(disabled: true) { password_field :password, label: 'Heslo' }

      expect(page).to have_css('input[type="password"][disabled]')
      expect(page).not_to have_css('.copy-field-btn')
    end
  end

  context 'the password failed validation' do
    it 'marks the input invalid and shows the message under it' do
      user.errors.add(:password, 'je příliš krátké')
      render_body { password_field :password, label: 'Heslo' }

      expect(page).to have_css('input[type="password"].is-invalid')
      expect(page).to have_css('.invalid-feedback', text: 'je příliš krátké')
    end
  end
end

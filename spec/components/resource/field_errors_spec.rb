# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'FormMixin field errors', type: :component do
  let(:component_class) do
    Class.new(FlexiAdmin::Components::Resource::FormComponent) do
      attr_accessor :body

      def self.name
        'FieldErrorsComponent'
      end

      def call
        instance_exec(&body)
      end
    end
  end

  let(:comment) do
    Comment.new(content: '').tap(&:valid?) # belongs_to :user is required -> error on :user
  end

  def render_body(resource, &body)
    component = component_class.new(resource, disabled: false)
    component.body = body
    render_inline(component)
  end

  context 'fields named like the params ("user[full_name]"), while the model has the error on :full_name' do
    let(:user) { User.new(full_name: '', email: 'a@b.cz').tap(&:valid?) }

    it 'marks a text input invalid and shows the message under it' do
      render_body(user) { text_field 'user[full_name]', label: 'Jméno' }

      expect(page).to have_css('input.is-invalid[name="user[full_name]"]')
      expect(page).to have_css('.invalid-feedback', text: user.errors[:full_name].first)
    end

    it 'does the same for a select' do
      user.errors.add(:role, 'není v seznamu')
      render_body(user) { select_field 'user[role]', label: 'Role', options: [%w[Admin admin]] }

      expect(page).to have_css('.invalid-feedback', text: 'není v seznamu')
    end
  end

  context 'a belongs_to picker field ("comment[user_id]"), while Rails reports the missing record on :user' do
    it 'shows that error on the _id field' do
      render_body(comment) { text_field 'comment[user_id]', label: 'Uživatel' }

      expect(page).to have_css('input.is-invalid[name="comment[user_id]"]')
      expect(page).to have_css('.invalid-feedback', text: comment.errors[:user].first)
    end
  end

  context 'fields named by the bare attribute (:email)' do
    it 'keep working as before' do
      user = User.new(full_name: 'X', email: '').tap(&:valid?)
      render_body(user) { text_field :email, label: 'Email' }

      expect(page).to have_css('input.is-invalid[name="email"]')
    end
  end

  context 'a host that already copies errors under the field names (siposervis FormErrors)' do
    it 'shows each message once, not twice' do
      user = User.new(full_name: '', email: 'a@b.cz').tap(&:valid?)
      user.errors.add('user[full_name]', user.errors[:full_name].first)
      render_body(user) { text_field 'user[full_name]', label: 'Jméno' }

      expect(page.find('.invalid-feedback').text).to eq(user.errors[:full_name].first)
    end
  end
end

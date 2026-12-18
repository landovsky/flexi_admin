# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'FormMixin field ids', type: :component do
  let(:component_class) do
    Class.new(FlexiAdmin::Components::Resource::FormComponent) do
      attr_accessor :body

      def self.name
        'FieldIdsComponent'
      end

      def call
        instance_exec(&body)
      end
    end
  end

  def render_body(&body)
    component = component_class.new(create(:user), disabled: false)
    component.body = body
    render_inline(component)
  end

  # label_tag emits for="user_full_name"; without a matching id, clicking the label focuses
  # nothing, screen readers announce an unlabelled input and Capybara cannot fill_in by label.
  context 'every field helper renders a label' do
    before do
      render_body do
        safe_join([
                    text_field('user[full_name]', label: 'Jméno'),
                    text_field('user[note]', label: 'Poznámka', expandable: true),
                    number_field('user[sign_in_count]', label: 'Počet'),
                    date_field('user[born_on]', label: 'Narozen'),
                    select_field('user[role]', label: 'Role', options: [%w[Admin admin]]),
                    checkbox_field('user[active]', label: 'Aktivní'),
                    text_area_field('user[bio]', label: 'Bio'),
                    password_field('user[password]', label: 'Heslo')
                  ])
      end
    end

    it 'gives each input the id its label points to' do
      fors = page.all('label[for]').map { |l| l[:for] }

      expect(fors).to contain_exactly('user_full_name', 'user_note', 'user_sign_in_count', 'user_born_on',
                                      'user_role', 'user_active', 'user_bio', 'user_password')
      fors.each { |id| expect(page).to have_css("input##{id}, select##{id}, textarea##{id}", count: 1) }
    end

    it 'puts the id on the checkbox, not on its hidden 0 companion' do
      expect(page).to have_css('input#user_active[type="checkbox"]')
      expect(page).not_to have_css('input#user_active[type="hidden"]')
    end
  end

  context 'the host passes its own id:' do
    it 'keeps it' do
      render_body { text_field('user[full_name]', label: 'Jméno', id: 'custom-name') }

      expect(page).to have_css('input#custom-name[name="user[full_name]"]')
    end
  end
end

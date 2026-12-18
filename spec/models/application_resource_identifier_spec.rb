# frozen_string_literal: true

require 'rails_helper'

# ApplicationResource#identifier was the turbo id ("user_1") and the form / frame ids were built
# from it. A model with its own `identifier` column (siposervis Membership: the flat number) had
# that column shadowed by the concern, and a host that restored the reader got "12" as its form id.
RSpec.describe FlexiAdmin::Models::Concerns::ApplicationResource do
  let(:flat_class) do
    stub_const('Flat', Class.new(ApplicationRecord) do
      self.table_name = 'users'
      include FlexiAdmin::Models::Concerns::ApplicationResource

      attribute :identifier, :string # stands in for a DB column of that name
    end)
  end

  let(:flat) { flat_class.create!(full_name: 'Byt', email: 'byt@example.cz', identifier: '12') }

  context 'a model with an identifier column' do
    it 'reads the column, not the turbo id' do
      expect(flat.identifier).to eq('12')
    end

    it 'keeps frame and form ids that do not depend on the column' do
      expect(flat.frame_id).to eq("flat_#{flat.id}")
      expect(flat.form_id).to eq("flat_#{flat.id}_form")
    end
  end

  context 'a model without one' do
    let(:user) { create(:user) }

    it 'still answers identifier with the turbo id, for hosts that call it' do
      expect(user.identifier).to eq("user_#{user.id}")
      expect(user.frame_id).to eq("user_#{user.id}")
      expect(user.form_id).to eq("user_#{user.id}_form")
    end
  end
end

RSpec.describe FlexiAdmin::Components::Resource::FormElementComponent, type: :component do
  it 'keeps the <form id> it always had ("user_1") on an ordinary model' do
    user = create(:user)
    render_inline(described_class.new(user, url: '/admin/users', css_class: 'f')) { |c| c.with_fields { '' } }

    expect(page).to have_css("turbo-frame#user_#{user.id}_form > form#user_#{user.id}")
  end

  it 'does not take the <form id> from an identifier column' do
    flat_class = stub_const('Flat', Class.new(ApplicationRecord) do
      self.table_name = 'users'
      include FlexiAdmin::Models::Concerns::ApplicationResource

      attribute :identifier, :string
      def identifier = self[:identifier] # a host restoring the column reader (siposervis)
    end)
    flat = flat_class.create!(full_name: 'Byt', email: 'byt2@example.cz', identifier: '12')
    render_inline(described_class.new(flat, url: '/admin/flats', css_class: 'f')) { |c| c.with_fields { '' } }

    expect(page).to have_css("form#flat_#{flat.id}")
    expect(page).not_to have_css('form#12')
  end
end

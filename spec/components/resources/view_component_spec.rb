# frozen_string_literal: true

require 'rails_helper'

RSpec.describe FlexiAdmin::Components::Resources::ViewComponent, type: :component do
  before { create_list(:user, 3) }

  context 'the record counter above every list' do
    it 'reads "3 záznamů" with nothing between the number and the word' do
      render_inline(described_class.new(build_context(resources: User.all, scope: 'users')))

      expect(page.find('[data-bulk-action-target="defaultText"]').text.strip).to eq('3 záznamů')
    end
  end
end

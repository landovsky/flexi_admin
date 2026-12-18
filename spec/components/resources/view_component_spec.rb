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

  context 'list state in the URL (config.list_url_state)' do
    let(:frame) { page.find('turbo-frame[data-controller="bulk-action"]', visible: :all) }

    around do |example|
      previous = FlexiAdmin::Config.configuration.instance_variable_get(:@list_url_state)
      example.run
    ensure
      FlexiAdmin::Config.configuration.list_url_state = previous
    end

    it 'leaves the attribute off for a host that did not opt in, so its URL never changes' do
      render_inline(described_class.new(build_context(resources: User.all, scope: 'users')))

      expect(frame['data-fa-url-state']).to be_nil
    end

    it 'tells the JS the chosen mode for a host that opted in' do
      FlexiAdmin::Config.configuration.list_url_state = :advance
      render_inline(described_class.new(build_context(resources: User.all, scope: 'users')))

      expect(frame['data-fa-url-state']).to eq('advance')
    end
  end
end

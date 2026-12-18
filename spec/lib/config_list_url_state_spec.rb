# frozen_string_literal: true

require 'rails_helper'

# config.list_url_state is opt-in: hosts that never set it must keep the URL-less sorting they had.
RSpec.describe FlexiAdmin::Config::Store, '#list_url_state' do
  subject(:store) { described_class.new }

  context 'a host that does not configure it' do
    it 'is off, so the list frame carries no data-fa-url-state and the JS leaves the URL alone' do
      expect(store.list_url_state).to be_nil
    end
  end

  context 'a host that writes `true`' do
    it 'means :advance, the AA-like behaviour where Back steps through sorts' do
      store.list_url_state = true
      expect(store.list_url_state).to eq(:advance)
    end
  end

  it 'accepts :replace and its string form (an env-driven config gives strings)' do
    store.list_url_state = 'replace'
    expect(store.list_url_state).to eq(:replace)
  end

  context 'a typo such as :push' do
    it 'fails loudly instead of silently keeping the URL unchanged' do
      store.list_url_state = :push
      expect { store.list_url_state }.to raise_error(ArgumentError, /list_url_state/)
    end
  end
end

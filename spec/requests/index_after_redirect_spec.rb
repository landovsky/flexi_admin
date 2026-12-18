# frozen_string_literal: true

require 'rails_helper'

# A button on the list POSTs, the host redirects back to the list with a flash, and Turbo follows
# the redirect asking for a turbo-stream. There is no fa_frame on that request, so the frame fell
# back to '_top', which is no element: the stream replaced nothing, the list stayed stale and the
# flash was used up without being shown.
RSpec.describe 'render_index answering the turbo-stream follow-up of a POST -> redirect', type: :request do
  let!(:user) { create(:user, full_name: 'Jan Novák', role: 'admin') }
  let(:turbo) { { 'Accept' => 'text/vnd.turbo-stream.html, text/html, application/xhtml+xml' } }

  before do
    post "/admin/test/flip_role/#{user.id}", headers: turbo
    expect(response).to have_http_status(:see_other)
    follow_redirect!(headers: turbo)
  end

  it 'replaces the list itself, so the changed row shows without a reload' do
    expect(response.media_type).to eq('text/vnd.turbo-stream.html')
    expect(response.body).to include('<turbo-stream action="replace" target="users">')
    expect(response.body).not_to include('target="_top"')
  end

  it 'appends the flash as a toast, so the user sees what happened' do
    expect(response.body).to include('<turbo-stream action="append" target="toasts">')
    expect(response.body).to include('Role změněna: Jan Novák → user')
  end
end

RSpec.describe 'render_index for sorting (no flash)', type: :request do
  before { create_list(:user, 2) }

  it 'still replaces just the list, with no toast stream' do
    get '/admin/users', params: { fa_sort: 'full_name', fa_order: 'asc' },
                        headers: { 'Accept' => 'text/vnd.turbo-stream.html' }

    expect(response.body).to include('<turbo-stream action="replace" target="users">')
    expect(response.body).not_to include('target="toasts"')
  end
end

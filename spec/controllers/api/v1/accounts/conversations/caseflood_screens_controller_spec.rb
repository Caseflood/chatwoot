require 'rails_helper'

RSpec.describe 'Caseflood screen at a message API', type: :request do
  let(:account) { create(:account) }
  let(:conversation) { create(:conversation, account: account) }
  let(:agent) { create(:user, account: account, role: :agent) }
  let(:screen_url) { 'https://caseflood.example.test/cs-inbox/screen' }
  let(:bridged) { create(:message, conversation: conversation, account: account, source_id: 'caseflood:abc123') }

  def ask(message, scope: nil)
    get caseflood_screen_api_v1_account_conversation_message_url(
      account_id: account.id, conversation_id: conversation.display_id, id: message.id
    ), params: { scope: scope }.compact, headers: agent.create_new_auth_token, as: :json
  end

  before do
    create(:inbox_member, inbox: conversation.inbox, user: agent)
    stub_const('ENV', ENV.to_hash.merge('CASEFLOOD_SCREEN_URL' => screen_url, 'CASEFLOOD_SCREEN_TOKEN' => 'screen-token'))
  end

  it 'refuses someone who is not signed in' do
    get caseflood_screen_api_v1_account_conversation_message_url(
      account_id: account.id, conversation_id: conversation.display_id, id: bridged.id
    )
    expect(response).to have_http_status(:unauthorized)
  end

  it 'asks Caseflood with the token for the message it came from and passes the playlist back' do
    stub = stub_request(:get, screen_url)
           .with(query: { message: 'caseflood:abc123', scope: 'app' }, headers: { 'Authorization' => 'Bearer screen-token' })
           .to_return(status: 200, body: { playlist: '#EXTM3U', segmentCount: 2, atMs: 5, fromMs: 1, toMs: 9 }.to_json)

    ask(bridged, scope: 'app')

    expect(stub).to have_been_requested
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to include('playlist' => '#EXTM3U', 'segmentCount' => 2, 'atMs' => 5)
  end

  it 'asks for the desktop view unless the app view is picked' do
    stub = stub_request(:get, screen_url).with(query: { message: 'caseflood:abc123', scope: 'desktop' })
                                         .to_return(status: 200, body: { segmentCount: 0 }.to_json)
    ask(bridged, scope: 'anything')
    expect(stub).to have_been_requested
  end

  it 'never calls Caseflood for a message that did not come from Caseflood' do
    plain = create(:message, conversation: conversation, account: account, source_id: 'email-123')
    ask(plain)
    expect(response).to have_http_status(:not_found)
    expect(a_request(:get, /caseflood/)).not_to have_been_made
  end

  it 'answers not found when Caseflood has no screen, and a gateway error when Caseflood refuses' do
    stub_request(:get, screen_url).with(query: hash_including({})).to_return(status: 404, body: '{}')
    ask(bridged)
    expect(response).to have_http_status(:not_found)

    stub_request(:get, screen_url).with(query: hash_including({})).to_return(status: 401, body: '{}')
    ask(bridged)
    expect(response).to have_http_status(:bad_gateway)
  end

  it 'does not open a message from a conversation the agent cannot see' do
    other = create(:conversation, account: account)
    hidden = create(:message, conversation: other, account: account, source_id: 'caseflood:zzz')
    get caseflood_screen_api_v1_account_conversation_message_url(
      account_id: account.id, conversation_id: other.display_id, id: hidden.id
    ), headers: agent.create_new_auth_token, as: :json
    expect(response).to have_http_status(:unauthorized)
  end

  it 'says it is not set up when the Caseflood address or token is missing' do
    stub_const('ENV', ENV.to_hash.merge('CASEFLOOD_SCREEN_URL' => '', 'CASEFLOOD_SCREEN_TOKEN' => ''))
    ask(bridged)
    expect(response).to have_http_status(:service_unavailable)
  end
end

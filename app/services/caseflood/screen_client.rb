class Caseflood::ScreenClient
  SCOPES = %w[desktop app].freeze
  TIMEOUT_SECONDS = 15
  SOURCE_PREFIX = 'caseflood:'.freeze

  Result = Struct.new(:status, :body)

  def at_message(source_id, scope:)
    return Result.new(:not_found, { error: 'Not a Caseflood message' }) unless source_id.to_s.start_with?(SOURCE_PREFIX)
    return Result.new(:service_unavailable, { error: 'Caseflood screen recordings are not set up' }) if url.blank? || token.blank?

    answer(fetch(source_id, SCOPES.include?(scope) ? scope : SCOPES.first))
  rescue Net::OpenTimeout, Net::ReadTimeout, SocketError, Errno::ECONNREFUSED, OpenSSL::SSL::SSLError
    Result.new(:bad_gateway, { error: 'Caseflood did not answer' })
  end

  private

  def url
    ENV.fetch('CASEFLOOD_SCREEN_URL', nil)
  end

  def token
    ENV.fetch('CASEFLOOD_SCREEN_TOKEN', nil)
  end

  def fetch(source_id, scope)
    HTTParty.get(
      url,
      query: { message: source_id, scope: scope },
      headers: { 'Authorization' => "Bearer #{token}" },
      timeout: TIMEOUT_SECONDS
    )
  end

  def answer(response)
    case response.code
    when 200 then Result.new(:ok, JSON.parse(response.body))
    when 404 then Result.new(:not_found, { error: 'No screen for that message' })
    else Result.new(:bad_gateway, { error: "Caseflood answered #{response.code}" })
    end
  rescue JSON::ParserError
    Result.new(:bad_gateway, { error: 'Caseflood sent an unreadable answer' })
  end
end

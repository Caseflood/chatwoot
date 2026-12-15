class Api::V1::Accounts::Conversations::CasefloodScreensController < Api::V1::Accounts::Conversations::BaseController
  def show
    message = @conversation.messages.find(params[:id])
    result = Caseflood::ScreenClient.new.at_message(message.source_id, scope: params[:scope])
    render json: result.body, status: result.status
  end
end

/* global axios */
import ApiClient from './ApiClient';

class CasefloodScreenAPI extends ApiClient {
  constructor() {
    super('conversations', { accountScoped: true });
  }

  atMessage(conversationId, messageId, scope) {
    return axios.get(
      `${this.url}/${conversationId}/messages/${messageId}/caseflood_screen`,
      { params: { scope } }
    );
  }
}

export default new CasefloodScreenAPI();

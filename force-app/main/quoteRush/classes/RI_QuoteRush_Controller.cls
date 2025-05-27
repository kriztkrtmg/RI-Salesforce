public class RI_QuoteRush_Controller {
	@AuraEnabled
	public static Integer getQuoteRushLeadId(Id accountId) {
		try {
			User currentUser = RI_QuoteRush_Helper.getCurrentUser();
			Account relatedAccount = RI_QuoteRush_Helper.getAccount(accountId);

			RI_QuoteRush_DTO.ClientDTO clientDTO = RI_QuoteRush_Helper.createClientDTO(relatedAccount, currentUser);
			RI_QuoteRush_DTO.RequestDTO requestDTO = new RI_QuoteRush_DTO.RequestDTO();
			requestDTO.Client = clientDTO;
			String leadId = RI_QuoteRush_Service.createLead(requestDTO);
			if (leadId != null) {
				return Integer.valueOf(leadId);
			}
		} catch (Exception e) {
			System.debug('Error processing account ' + accountId + ': ' + e.getMessage());
		}
        return null;
	}
}
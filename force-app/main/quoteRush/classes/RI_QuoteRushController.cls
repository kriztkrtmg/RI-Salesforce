public class RI_QuoteRushController {
    @AuraEnabled
    public static Integer getQuoteRushLeadId(Id accountId) {
        try {
            User currentUser = RI_QuoteRushHelper.getCurrentUser();
            Account relatedAccount = RI_QuoteRushHelper.getAccount(accountId);

            RI_QuoteRushDTO.ClientDTO clientDTO = RI_QuoteRushHelper.createClientDTO(relatedAccount, currentUser);
            RI_QuoteRushDTO.RequestDTO requestDTO = new RI_QuoteRushDTO.RequestDTO();
            requestDTO.Client = clientDTO;
            String leadId = RI_QuoteRushService.createLead(requestDTO);
            if (leadId != null) {
                return Integer.valueOf(leadId);
            }
        } catch (Exception e) {
            System.debug('Error processing account ' + accountId + ': ' + e.getMessage());
        }
        return null;
    }
}

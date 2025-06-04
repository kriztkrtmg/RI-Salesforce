/**
 * @description Controller class for QuoteRush, exposes Aura-enabled methods for lead creation from Account.
 * @author Christopher Thokar
 * @last modified on 06-04-2025
 */
public class RI_QuoteRushController {
    /**
     * @description Retrieves the QuoteRush lead Id for a given Account by creating a lead via the QuoteRush API.
     * @param accountId The Id of the Account to process.
     * @return Integer The QuoteRush lead Id, or null if creation failed.
     */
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

/**
 * @description Service class for handling updates during the submission process
 * @author Bisoj
 * @date 2025-01-27
 */
public with sharing class RI_SubmissionUpdateService {
    /**
     * @description Updates the won quote when issuing carrier or premium amount changes in submission
     * @param policyId The policy ID
     * @param newIssuingCarrierId The new issuing carrier ID
     * @param newPremiumAmount The new premium amount
     * @return Boolean True if update was successful
     */
    @AuraEnabled
    public static Boolean updateWonQuoteFromSubmission(Id policyId, Id newIssuingCarrierId, Decimal newPremiumAmount) {
        try {
            // Find the won quote for this policy
            List<Proposed_Carrier__c> wonQuotes = [
                SELECT Id, Carrier_Name__c, Premium__c, Status__c
                FROM Proposed_Carrier__c
                WHERE Policy__c = :policyId AND Status__c = 'Won'
                LIMIT 1
            ];

            if (wonQuotes.isEmpty()) {
                throw new AuraHandledException('No won quote found for this policy.');
            }

            Proposed_Carrier__c wonQuote = wonQuotes[0];
            Boolean hasChanges = false;

            // Update carrier if different
            if (newIssuingCarrierId != null && wonQuote.Carrier_Name__c != newIssuingCarrierId) {
                wonQuote.Carrier_Name__c = newIssuingCarrierId;
                hasChanges = true;
            }

            // Update premium if different
            if (newPremiumAmount != null && wonQuote.Premium__c != newPremiumAmount) {
                wonQuote.Premium__c = newPremiumAmount;
                hasChanges = true;
            }

            // Only update if there are actual changes
            if (hasChanges) {
                update wonQuote;
            }

            return true;
        } catch (Exception e) {
            throw new AuraHandledException('Error updating won quote: ' + e.getMessage());
        }
    }

    /**
     * @description Gets the won quote information for a policy
     * @param policyId The policy ID
     * @return Proposed_Carrier__c The won quote record
     */
    @AuraEnabled
    public static Proposed_Carrier__c getWonQuote(Id policyId) {
        try {
            List<Proposed_Carrier__c> wonQuotes = [
                SELECT Id, Carrier_Name__c, Premium__c, Status__c, Carrier_Name__r.Name
                FROM Proposed_Carrier__c
                WHERE Policy__c = :policyId AND Status__c = 'Won'
                LIMIT 1
            ];

            return wonQuotes.isEmpty() ? null : wonQuotes[0];
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving won quote: ' + e.getMessage());
        }
    }
}

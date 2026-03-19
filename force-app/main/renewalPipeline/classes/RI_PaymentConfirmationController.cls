/**
 * @description Controller for Update Payment Confirmation LWC. Updates policy renewal payment
 * confirmation, creates history records, and returns history for display.
 * @group Renewal Pipeline
 **/
public with sharing class RI_PaymentConfirmationController {
    /**
     * @description Returns payment confirmation history for a policy (newest first).
     * @param policyId Policy Id
     * @return List of maps: id, createdDate (ISO string), createdByName, confirmed, notes
     */
    @AuraEnabled(cacheable=false)
    public static List<Map<String, Object>> getPaymentConfirmationHistory(Id policyId) {
        if (policyId == null) {
            return new List<Map<String, Object>>();
        }
        if (!Schema.sObjectType.Payment_Confirmation_History__c.isAccessible()) {
            return new List<Map<String, Object>>();
        }
        List<Map<String, Object>> result = new List<Map<String, Object>>();
        try {
            List<Payment_Confirmation_History__c> histories = [
                SELECT Id, CreatedDate, CreatedBy.Name, Renewal_Payment_Confirmed__c, Notes__c
                FROM Payment_Confirmation_History__c
                WHERE Policy__c = :policyId
                ORDER BY CreatedDate DESC
                LIMIT 100
            ];
            for (Payment_Confirmation_History__c h : histories) {
                Map<String, Object> row = new Map<String, Object>{
                    'id' => h.Id,
                    'createdDate' => h.CreatedDate != null ? h.CreatedDate.format() : '',
                    'createdByName' => h.CreatedBy != null ? h.CreatedBy.Name : '',
                    'confirmed' => Boolean.valueOf(h.Renewal_Payment_Confirmed__c),
                    'notes' => h.Notes__c != null ? h.Notes__c : ''
                };
                result.add(row);
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error loading history: ' + e.getMessage());
        }
        return result;
    }

    /**
     * @description Updates the policy Renewal_Payment_Confirmed__c and creates a new history record.
     * @param policyId Policy Id
     * @param confirmed New confirmation value
     * @param notes Optional notes for this update
     */
    @AuraEnabled
    public static void savePaymentConfirmation(Id policyId, Boolean confirmed, String notes) {
        if (policyId == null) {
            throw new AuraHandledException('Policy ID is required.');
        }
        String notesVal = notes != null ? notes.trim() : '';

        if (Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            try {
                update new VRNA__Policy__c(Id = policyId, Renewal_Payment_Confirmed__c = Boolean.valueOf(confirmed));
            } catch (Exception e) {
                throw new AuraHandledException('Error updating policy: ' + e.getMessage());
            }
        }

        if (Schema.sObjectType.Payment_Confirmation_History__c.isCreateable()) {
            try {
                insert new Payment_Confirmation_History__c(
                    Policy__c = policyId,
                    Renewal_Payment_Confirmed__c = Boolean.valueOf(confirmed),
                    Notes__c = notesVal
                );
            } catch (Exception e) {
                throw new AuraHandledException('Error saving history: ' + e.getMessage());
            }
        }
    }
}

public with sharing class RI_UnderwritingClaimHandlerController {
    
    /**
     * @description Updates the policy's Sub_Producer_2 field with the employee account ID using system-level permissions
     * @param policyId The ID of the policy to update
     * @param employeeAccountId The employee account ID to set as Sub_Producer_2
     * @return Boolean True if successful, false otherwise
     */
    @AuraEnabled
    public static Boolean updatePolicySubProducer2(Id policyId, Id employeeAccountId) {
        try {
            if (policyId == null || employeeAccountId == null) {
                throw new AuraHandledException('Policy ID and Employee Account ID are required');
            }
            
            // Use the without sharing inner class to update with system permissions
            return new RI_WithoutSharingPolicyUpdater().updatePolicySubProducer2(policyId, employeeAccountId);
            
        } catch (Exception e) {
            Logger.error('Error updating policy Sub_Producer_2: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error updating policy: ' + e.getMessage());
        }
    }
    
    /**
     * @description Inner class without sharing to perform policy updates with system-level permissions
     */
    private without sharing class RI_WithoutSharingPolicyUpdater {
        
        /**
         * @description Updates the policy's Sub_Producer_2 field with system-level permissions
         * @param policyId The ID of the policy to update
         * @param employeeAccountId The employee account ID to set as Sub_Producer_2
         * @return Boolean True if successful, false otherwise
         */
        public Boolean updatePolicySubProducer2(Id policyId, Id employeeAccountId) {
            try {
                VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(
                    Id = policyId,
                    VRNA__Sub_Producer_2__c = employeeAccountId
                );
                
                update policyToUpdate;
                Logger.info('Successfully updated policy Sub_Producer_2: ' + policyId + ' with employee account: ' + employeeAccountId);
                Logger.saveLog();
                return true;
                
            } catch (Exception e) {
                Logger.error('Error in without sharing policy update: ' + e.getMessage(), e);
                Logger.saveLog();
                return false;
            }
        }
    }
}
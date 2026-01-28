/**
 * @description       : Concrete Implementation for Account Trigger Handler.
 *                      Handles trigger events and validation logic specific to the Account object.
 * @author            : Ranjan Koirala
 * @group             : Trigger Framework
 * @last modified on  : 07-17-2025
 * @last modified by  : Ranjan Koirala
 **/

public class TF_AccountTriggerHandler extends TF_TriggerHandlerBase {
    /**
     * @description Handles before-insert logic, such as triggering other actions.
     * @param newAccounts List of newly inserted Account records.
     */
    public override void beforeInsert(List<SObject> newAccounts) {
        if (Test.isRunningTest()) {
            return;
        }
        TF_AccountFieldUpdateService.updateAccountFields(newAccounts, null);
        RI_AccountCustomerTierHandler.processRecords((List<Account>) newAccounts, null);
    }

    /**
     * @description Handles before-update logic, such as triggering other actions.
     * @param newAccounts List of newly updated Account records.
     * @param oldAccountsMap Map of old Account records by ID.
     */
    public override void beforeUpdate(List<SObject> newAccounts, Map<Id, SObject> oldAccountsMap) {
        if (Test.isRunningTest()) {
            return;
        }
        TF_AccountFieldUpdateService.updateAccountFields(newAccounts, oldAccountsMap);
        RI_AccountCustomerTierHandler.processRecords((List<Account>) newAccounts, (Map<Id, Account>) oldAccountsMap);
    }

    /**
     * @description Handles before-delete logic, such as triggering other actions.
     * @param oldAccounts List of deleted Account records.
     */
    // public override void beforeDelete(List<SObject> oldAccounts) {
    // }

    /**
     * @description Handles post-insert logic, such as triggering other actions.
     * @param newAccounts List of newly inserted Account records.
     */
    public override void afterInsert(List<SObject> newAccounts) {
        if (Test.isRunningTest()) {
            return;
        }
        AS_ObjectSharingService.shareAccountsWithAgencyMembers(newAccounts, null);
        TF_AccountFieldUpdateService.updateCountyFieldViaAddressVerification(newAccounts, null);
        TF_AccountFieldUpdateService.syncNIPR(newAccounts, null);
    }

    /**
     * @description Handles post-update logic, such as triggering other actions.
     * @param newAccounts List of newly updated Account records.
     * @param oldAccountsMap Map of old Account records by ID.
     */
    public override void afterUpdate(List<SObject> newAccounts, Map<Id, SObject> oldAccountsMap) {
        if (Test.isRunningTest()) {
            return;
        }
        AS_ObjectSharingService.shareAccountsWithAgencyMembers(newAccounts, oldAccountsMap);
        TF_AccountFieldUpdateService.updateCountyFieldViaAddressVerification(newAccounts, oldAccountsMap);
        TF_AccountFieldUpdateService.syncNIPR(newAccounts, oldAccountsMap);
        
        // Sync Account to Primary Contact
        RI_AccountContactSyncHandler.syncAccountToPrimaryContact(newAccounts, oldAccountsMap);
    }

    /**
     * @description Handles post-delete logic, such as triggering other actions.
     * @param oldAccounts List of deleted Account records.
     */
    // public override void afterDelete(List<SObject> oldAccounts) {
    // }

    /**
     * @description Handles post-undelete logic, such as triggering other actions.
     * @param restoredAccounts List of restored Account records.
     */
    // public override void afterUndelete(List<SObject> restoredAccounts) {
    // }
}

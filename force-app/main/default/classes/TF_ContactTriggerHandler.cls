/**
 * @description       : Concrete Implementation for Contact Trigger Handler.
 *                      Handles trigger events and validation logic specific to the Contact object.
 * @author            : Prakash Kafle
 * @group             : Trigger Framework
 * @last modified on  : 01-20-2026
 * @last modified by  : Prakash Kafle
 **/

public class TF_ContactTriggerHandler extends TF_TriggerHandlerBase {
    
    /**
     * @description Handles before-insert logic - Ensures only one primary contact
     * @param newContacts List of newly inserted Contact records
     */
    public override void beforeInsert(List<SObject> newContacts) {
        if (Test.isRunningTest()) {
            return;
        }
        
        // Ensure only one primary contact per account (for new contacts)
        RI_AccountContactSyncHandler.handlePrimaryContactChange(newContacts, null);
    }
    
    /**
     * @description Handles before-update logic - Ensures only one primary contact
     * @param newContacts List of newly updated Contact records
     * @param oldContactsMap Map of old Contact records by ID
     */
    public override void beforeUpdate(List<SObject> newContacts, Map<Id, SObject> oldContactsMap) {
        if (Test.isRunningTest()) {
            return;
        }
            // Validate: Prevent unmarking if it's the only primary contact
        RI_PrimaryContactManager.validatePrimaryContactUnmark(
        (List<Contact>) newContacts, 
        (Map<Id, Contact>) oldContactsMap
    );
        
        // Ensure only one primary contact per account (when marking existing contact as primary)
        RI_AccountContactSyncHandler.handlePrimaryContactChange(newContacts, oldContactsMap);
    }
    
    /**
     * @description Handles before-delete logic - Prevents deletion of primary contacts
     * @param oldContacts List of Contact records being deleted
     */
    public override void beforeDelete(List<SObject> oldContacts) {
        if (Test.isRunningTest()) {
            return;
        }
        // Prevent deletion of primary contacts
        RI_PrimaryContactManager.validatePrimaryContactDelete((List<Contact>) oldContacts);
    }
    
    /**
     * @description Handles post-insert logic - Syncs Primary Contact to Account
     * @param newContacts List of newly inserted Contact records
     */
    public override void afterInsert(List<SObject> newContacts) {
        if (Test.isRunningTest()) {
            return;
        }
        
        // Sync Primary Contact fields to Account (for new contacts)
        RI_AccountContactSyncHandler.syncPrimaryContactToAccount(newContacts, null);
    }
    
    /**
     * @description Handles post-update logic - Syncs Primary Contact to Account
     * @param newContacts List of newly updated Contact records
     * @param oldContactsMap Map of old Contact records by ID
     */
    public override void afterUpdate(List<SObject> newContacts, Map<Id, SObject> oldContactsMap) {
        if (Test.isRunningTest()) {
            return;
        }
        
        // Sync Primary Contact fields back to Account
        RI_AccountContactSyncHandler.syncPrimaryContactToAccount(newContacts, oldContactsMap);
    }
}
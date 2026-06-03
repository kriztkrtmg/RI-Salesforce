/**
 * @description RI_CallbackParentAdapter implementation for Submission__c.
 *              Knows that Submission__c stores its linked callback Name on
 *              the Callback_Name__c text field. Registered with
 *              RI_CallbackParentRegistry.
 *
 *              Instantiated by the registry — needs a public no-arg
 *              constructor (the implicit default suffices).
 */
public with sharing class RI_SubmissionCallbackAdapter implements RI_CallbackParentAdapter {
    public String getParentObjectName() {
        return 'Submission__c';
    }

    public String readCallbackName(Id parentId) {
        if (parentId == null) {
            return null;
        }
        List<Submission__c> rows = [SELECT Callback_Name__c FROM Submission__c WHERE Id = :parentId LIMIT 1];
        return rows.isEmpty() ? null : rows[0].Callback_Name__c;
    }

    public void writeCallbackName(Id parentId, String callbackName) {
        if (parentId == null) {
            return;
        }
        Database.update(new Submission__c(Id = parentId, Callback_Name__c = callbackName), true);
    }
}

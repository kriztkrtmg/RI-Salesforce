/**
 * @description       : Test class for RI_DocumentItemTriggerHandler
 * @author            : Auto
 * @last modified on  : 2025-01-16
 */
@isTest
private class RI_DocumentItemTriggerHandler_TEST {
    @testSetup
    static void setupTestData() {
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.VRNA__Email__c = 'test@example.com';
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        testPolicy.VRNA__Department__c = 'Personal';
        testPolicy.VRNA__Policy_Type__c = 'Homeowners';
        insert testPolicy;
    }

    /**
     * @description Test insert with Status = 'Uploaded' - should set field to 'Yes'
     */
    @isTest
    static void testInsertUploadedStatus() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Document_Item__c docItem = new Document_Item__c();
        docItem.Parent_Record_Id__c = String.valueOf(policy.Id);
        docItem.Parent_Object_Type__c = 'Policy';
        docItem.Document_Type__c = 'Proof of Prior';
        docItem.VDocs_GenCode__c = 'AUTOPOP';
        docItem.Status__c = 'Uploaded';
        docItem.VDocs_Document_ID__c = 'VDOCS123'; // Required for Uploaded status
        docItem.Source__c = 'Test';

        Test.startTest();
        insert docItem;
        Test.stopTest();

        // Verify Policy field was updated to 'Yes'
        VRNA__Policy__c updatedPolicy = [
            SELECT Proof_of_Prior__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals('Yes', updatedPolicy.Proof_of_Prior__c, 'Policy field should be set to Yes');
    }

    /**
     * @description Test insert with Status = 'E-Sign Completed' - should set field to 'Yes'
     */
    @isTest
    static void testInsertESignCompletedStatus() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Document_Item__c docItem = new Document_Item__c();
        docItem.Parent_Record_Id__c = String.valueOf(policy.Id);
        docItem.Parent_Object_Type__c = 'Policy';
        docItem.Document_Type__c = 'Proof of Prior';
        docItem.VDocs_GenCode__c = 'AUTOPOP';
        docItem.Status__c = 'E-Sign Completed';
        docItem.ESign_Submission_ID__c = 'ESIGN123'; // Required for E-Sign statuses
        docItem.Source__c = 'Test';

        Test.startTest();
        insert docItem;
        Test.stopTest();

        // Verify Policy field was updated to 'Yes'
        VRNA__Policy__c updatedPolicy = [
            SELECT Proof_of_Prior__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals('Yes', updatedPolicy.Proof_of_Prior__c, 'Policy field should be set to Yes');
    }

    /**
     * @description Test update with status change from 'E-Sign Requested' to 'E-Sign Completed'
     */
    @isTest
    static void testUpdateESignRequestedToCompleted() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Document_Item__c docItem = new Document_Item__c();
        docItem.Parent_Record_Id__c = String.valueOf(policy.Id);
        docItem.Parent_Object_Type__c = 'Policy';
        docItem.Document_Type__c = 'Proof of Homeownership Discount';
        docItem.VDocs_GenCode__c = 'PLAUTOPOH';
        docItem.Status__c = 'E-Sign Requested';
        docItem.ESign_Submission_ID__c = 'ESIGN123'; // Required for E-Sign statuses
        docItem.Source__c = 'Test';
        insert docItem;

        Test.startTest();
        docItem.Status__c = 'E-Sign Completed';
        update docItem;
        Test.stopTest();

        // Verify Policy field was updated to 'Yes'
        VRNA__Policy__c updatedPolicy = [
            SELECT Proof_of_Homeownership_Discount_applied__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals(
            'Yes',
            updatedPolicy.Proof_of_Homeownership_Discount_applied__c,
            'Policy field should be set to Yes'
        );
    }

    /**
     * @description Test that non-Policy parent records are not processed
     */
    @isTest
    static void testNonPolicyParentNotProcessed() {
        Account testAccount = [SELECT Id FROM Account LIMIT 1];

        Document_Item__c docItem = new Document_Item__c();
        docItem.Parent_Record_Id__c = String.valueOf(testAccount.Id);
        docItem.Parent_Object_Type__c = 'Account';
        docItem.Document_Type__c = 'Signed Application';
        docItem.VDocs_GenCode__c = 'SIGNAPP';
        docItem.Status__c = 'Requested';
        docItem.Source__c = 'Test';

        Test.startTest();
        insert docItem;
        Test.stopTest();

        // Verify no error occurred and document was created
        List<Document_Item__c> createdItems = [
            SELECT Id
            FROM Document_Item__c
            WHERE Id = :docItem.Id
        ];
        System.assertEquals(1, createdItems.size(), 'Document Item should be created');
    }

    /**
     * @description Test that documents without GenCode or Document Type mapping are skipped
     */
    @isTest
    static void testNoMappingSkipped() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Document_Item__c docItem = new Document_Item__c();
        docItem.Parent_Record_Id__c = String.valueOf(policy.Id);
        docItem.Parent_Object_Type__c = 'Policy';
        docItem.Document_Type__c = 'Unknown Document';
        docItem.VDocs_GenCode__c = 'UNKNOWN';
        docItem.Status__c = 'Requested';
        docItem.Source__c = 'Test';

        Test.startTest();
        insert docItem;
        Test.stopTest();

        // Verify document was created but no policy field was updated
        // (No exception should occur)
        List<Document_Item__c> createdItems = [
            SELECT Id
            FROM Document_Item__c
            WHERE Id = :docItem.Id
        ];
        System.assertEquals(1, createdItems.size(), 'Document Item should be created');
    }

    /**
     * @description Test that status change is required for update to process
     */
    @isTest
    static void testUpdateWithoutStatusChange() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Document_Item__c docItem = new Document_Item__c();
        docItem.Parent_Record_Id__c = String.valueOf(policy.Id);
        docItem.Parent_Object_Type__c = 'Policy';
        docItem.Document_Type__c = 'PIP Rejected';
        docItem.VDocs_GenCode__c = 'AUTOPIPREJ';
        docItem.Status__c = 'Requested';
        docItem.Source__c = 'Test';
        insert docItem;

        // Get initial policy state
        VRNA__Policy__c policyBefore = [
            SELECT PIP_rejected__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        String initialValue = policyBefore.PIP_rejected__c;

        Test.startTest();
        // Update other field but not status
        docItem.Notes__c = 'Updated notes';
        update docItem;
        Test.stopTest();

        // Verify Policy field was not changed
        VRNA__Policy__c policyAfter = [
            SELECT PIP_rejected__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals(
            initialValue,
            policyAfter.PIP_rejected__c,
            'Policy field should not change when status does not change'
        );
    }

    /**
     * @description Test Document Type fallback (Policy Document -> NFIP_Policy_Submitted__c)
     */
    @isTest
    static void testDocumentTypeFallback() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Document_Item__c docItem = new Document_Item__c();
        docItem.Parent_Record_Id__c = String.valueOf(policy.Id);
        docItem.Parent_Object_Type__c = 'Policy';
        docItem.Document_Type__c = 'Policy Document';
        docItem.VDocs_GenCode__c = null; // No GenCode
        docItem.Status__c = 'Uploaded';
        docItem.VDocs_Document_ID__c = 'VDOCS123'; // Required for Uploaded status
        docItem.Source__c = 'Test';

        Test.startTest();
        insert docItem;
        Test.stopTest();

        // Verify Policy field was updated using Document Type mapping
        VRNA__Policy__c updatedPolicy = [
            SELECT NFIP_policy_submitted__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals(
            'Yes',
            updatedPolicy.NFIP_policy_submitted__c,
            'Policy field should be set to Yes using Document Type mapping'
        );
    }

    /**
     * @description Test that Pending status is not processed
     */
    @isTest
    static void testPendingStatusNotProcessed() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Document_Item__c docItem = new Document_Item__c();
        docItem.Parent_Record_Id__c = String.valueOf(policy.Id);
        docItem.Parent_Object_Type__c = 'Policy';
        docItem.Document_Type__c = 'Terrorism Form';
        docItem.VDocs_GenCode__c = 'SIGNTRIA';
        docItem.Status__c = 'Pending';
        docItem.Source__c = 'Test';

        Test.startTest();
        insert docItem;
        Test.stopTest();

        // Verify Policy field was not updated
        VRNA__Policy__c updatedPolicy = [
            SELECT Terrorism_Form_signed_if_rejected__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals(
            null,
            updatedPolicy.Terrorism_Form_signed_if_rejected__c,
            'Policy field should not be updated for Pending status'
        );
    }
}

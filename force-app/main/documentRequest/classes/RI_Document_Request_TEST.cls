/**
 * @description Test class for RI_Document_Request class.
 * Tests document request creation, updates, and related functionality.
 * @author            : Nabin Shrestha
 * @group             : Document Request
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
@IsTest
public with sharing class RI_Document_Request_TEST {

    /**
     * @description Creates test data for document request testing
     * @return Document_Request__c The created document request record
     */
    public static Document_Request__c createDocumentRequest() {
        Account account = RI_TestUtility.createAccount('Personal Account');
        insert account;

        Contact contact = RI_TestUtility.createContactFromAccount(account);
        insert contact;
        
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        Document_Request__c docRequestRecord = RI_TestUtility.createDocumentRequest(false);
        docRequestRecord.Policy__c = policy.Id;
        docRequestRecord.Status__c = 'New';
        docRequestRecord.Type__c = 'Personal';
        docRequestRecord.Product_Type__c = 'AUTO';
        docRequestRecord.Document_Types__c = 'Drivers_License';
        docRequestRecord.Other_Documents__c = 'Other Doc, Birth Certificate';
        return docRequestRecord;
    }

    /**
     * @description Tests document request creation functionality
     * Verifies that a document request can be successfully created
     */
    @IsTest
    private static void testDocumentRequestInsert() {
        Boolean exp;
        String expMessage = '';

        Test.startTest();
        try {
            Document_Request__c documentRequest = createDocumentRequest();
            insert documentRequest;
            exp = false;
        } catch (Exception ex) {
            exp = true;
            expMessage = ex.getMessage();             
        }
        System.assertEquals(false, exp, expMessage);
        Test.stopTest();
    }

    /**
     * @description Tests document request update functionality
     * Verifies that a document request can be successfully updated with status and link
     */
    @IsTest
    private static void testDocumentRequestUpdate() {
        Boolean exp;
        String expMessage = '';

        Test.startTest();
        try {
            Document_Request__c documentRequest = createDocumentRequest();
            insert documentRequest;
            
            documentRequest.Status__c = 'Sent';
            documentRequest.Document_Request_Link__c = 'https://renegadeinsurance.com';
            update documentRequest;

            exp = false;
        } catch (Exception ex) {
            exp = true;
            expMessage = ex.getMessage();             
        }
        System.assertEquals(false, exp, expMessage);
        Test.stopTest();
    }
}
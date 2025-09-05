/**
 * @description Trigger handler for Document_Request__c object that manages document request processing,
 * email sending, and callout operations. Handles both regular document requests and those created
 * from underwriting submissions with different email routing logic.
 * @author Sumee
 * @date 2025-08-25
 */
public with sharing class RI_Document_Request {
    private List<Document_Request__c> newList;
    private Map<Id, Document_Request__c> oldMap;

    /**
     * @description Constructor for the Document Request trigger handler
     * @param newList List of new Document_Request__c records
     * @param oldMap Map of old Document_Request__c records by ID
     */
    public RI_Document_Request(List<Document_Request__c> newList, Map<Id, Document_Request__c> oldMap) {
        this.newList = newList;
        this.oldMap = oldMap;
    }

    /**
     * @description Main execution method that routes trigger events to appropriate handlers
     */
    public void execute() {
        if (Trigger.isAfter && Trigger.isInsert) {
            createCalloutToGenerateShortLink();
        }
        if (Trigger.isAfter && Trigger.isUpdate) {
            validateAndSendClientEmail();
        }
        if (Trigger.isBefore && (Trigger.isInsert || Trigger.isUpdate)) {
            updateDocumentTypesForEmailTemplate();
        }
    }
    /**
     * @description Method to create callout request to Precis for generating short links
     */
    private void createCalloutToGenerateShortLink() {
        List<Document_Request__c> docRequestRecords = RI_DocumentRequestValidationService.getDocumentRequestsForCallout(
            newList
        );

        if (docRequestRecords.isEmpty()) {
            return;
        }

        List<Id> userIds = RI_DocumentRequestValidationService.getUserIdsFromDocumentRequests(docRequestRecords);
        List<Id> policyIds = RI_DocumentRequestValidationService.getPolicyIdsFromDocumentRequests(docRequestRecords);

        Map<Id, User> userByUserIds = new Map<Id, User>(RI_UserSelector.getUsersByIds(userIds));

        if (userByUserIds.isEmpty() || policyIds.isEmpty()) {
            return;
        }

        List<VRNA__Policy__c> documentAssociatedPolicies = RI_DocumentRequestDataService.getAssociatedPolicies(
            policyIds
        );
        List<Id> accountIds = new List<Id>();

        for (VRNA__Policy__c policy : documentAssociatedPolicies) {
            accountIds.add(policy.VRNA__Account__c);
        }

        List<Account> documentAssociatedAccounts = RI_AccountSelector.getAccountsByAccountIds(accountIds);

        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>(documentAssociatedPolicies);
        Map<Id, Account> accountsMap = new Map<Id, Account>(documentAssociatedAccounts);

        Map<Id, RI_DocumentRequestPayload> formRequests = new Map<Id, RI_DocumentRequestPayload>();

        for (Document_Request__c docRequest : docRequestRecords) {
            if (userByUserIds.containsKey(docRequest.OwnerId)) {
                VRNA__Policy__c associatedPolicy = policyMap.get(docRequest.Policy__c);

                // Get client representative info for UW submissions
                Map<String, String> clientRepresentativeInfo = RI_DocumentRequestClientInfoService.getClientRepresentativeInfo(
                    docRequest
                );

                formRequests.put(
                    docRequest.Id,
                    RI_DocumentRequestPayloadBuilder.buildRequestPayloadForCallout(
                        docRequest,
                        userByUserIds.get(docRequest.OwnerId),
                        accountsMap.get(associatedPolicy.VRNA__Account__c),
                        clientRepresentativeInfo
                    )
                );
            }
        }

        if (formRequests.isEmpty()) {
            return;
        }

        if (!Test.isRunningTest()) {
            System.enqueueJob(new RI_DocumentRequestQueueable(formRequests));
        }
    }

    /**
     * @description Validate fields and send email containing short url to client
     */
    private void validateAndSendClientEmail() {
        List<Document_Request__c> updatedDocReqRecords = RI_DocumentRequestValidationService.getUpdatedDocumentRequests(
            newList,
            oldMap
        );

        if (updatedDocReqRecords.isEmpty()) {
            return;
        }

        // Get all necessary data for both regular and underwriting submission requests
        RI_DocumentRequestDataService.DocumentRequestData data = RI_DocumentRequestDataService.getDocumentRequestData(
            updatedDocReqRecords
        );

        // Send emails using the email service
        RI_DocumentRequestEmailService.EmailTemplateConfig templateConfig = RI_DocumentRequestEmailService.getEmailTemplates();
        Map<Id, RI_DocumentRequestEmailService.EmailRecipient> emailRecipients = buildEmailRecipients(
            updatedDocReqRecords,
            data
        );

        RI_DocumentRequestEmailService.sendDocumentRequestEmails(updatedDocReqRecords, emailRecipients, templateConfig);
    }

    /**
     * @description Build email recipients map for document requests
     * @param updatedDocReqRecords List of document requests
     * @param data Document request data
     * @return Map<Id, RI_DocumentRequestEmailService.EmailRecipient> Map of document request ID to email recipient
     */
    private Map<Id, RI_DocumentRequestEmailService.EmailRecipient> buildEmailRecipients(
        List<Document_Request__c> updatedDocReqRecords,
        RI_DocumentRequestDataService.DocumentRequestData data
    ) {
        Map<Id, RI_DocumentRequestEmailService.EmailRecipient> emailRecipients = new Map<Id, RI_DocumentRequestEmailService.EmailRecipient>();

        for (Document_Request__c docRequest : updatedDocReqRecords) {
            RI_DocumentRequestEmailService.EmailRecipient recipient = createEmailRecipient(docRequest, data);
            if (recipient != null) {
                emailRecipients.put(docRequest.Id, recipient);
            }
        }

        return emailRecipients;
    }

    /**
     * @description Create email recipient for document request
     * @param docRequest The document request record
     * @param data Document request data
     * @return RI_DocumentRequestEmailService.EmailRecipient The email recipient, or null if not applicable
     */
    private RI_DocumentRequestEmailService.EmailRecipient createEmailRecipient(
        Document_Request__c docRequest,
        RI_DocumentRequestDataService.DocumentRequestData data
    ) {
        if (
            docRequest.Created_From_Underwriting_Submission__c == true &&
            data.documentRequestToEmailMap.containsKey(docRequest.Id)
        ) {
            String contactId = data.documentRequestToContactIdMap.get(docRequest.Id);
            return new RI_DocumentRequestEmailService.EmailRecipient(
                data.documentRequestToEmailMap.get(docRequest.Id),
                data.documentRequestToNameMap.get(docRequest.Id),
                contactId,
                true
            );
        } else if (
            docRequest.Created_From_Underwriting_Submission__c != true &&
            data.policyIdVsAccount.containsKey(docRequest.Policy__c)
        ) {
            Account recipientAccount = data.policyIdVsAccount.get(docRequest.Policy__c);
            if (
                String.isNotBlank(recipientAccount.VRNA__Email__c) &&
                data.accountToContactMap.containsKey(recipientAccount.Id)
            ) {
                return new RI_DocumentRequestEmailService.EmailRecipient(
                    recipientAccount.VRNA__Email__c,
                    recipientAccount.VRNA__First_Name__c,
                    data.accountToContactMap.get(recipientAccount.Id),
                    false
                );
            }
        }
        return null;
    }

    /**
     * @description Update Document_Types_for_Email_Template__c field based on Document_Types__c and Other_Documents__c
     */
    private void updateDocumentTypesForEmailTemplate() {
        if (!Schema.sObjectType.Document_Request__c.isUpdateable()) {
            Logger.error('Insufficient permissions to update Document_Request__c records');
            return;
        }

        for (Document_Request__c docReq : newList) {
            if (needsDocumentTypeUpdate(docReq)) {
                updateDocTypeField(docReq);
            }
        }
    }

    /**
     * @description Check if document request needs document type field update
     * @param docReq The document request record
     * @return Boolean True if update is needed, false otherwise
     */
    private Boolean needsDocumentTypeUpdate(Document_Request__c docReq) {
        if (oldMap == null) {
            return String.isNotBlank(docReq.Document_Types__c) || String.isNotBlank(docReq.Other_Documents__c);
        }

        Document_Request__c oldDocReq = oldMap.get(docReq.Id);
        return docReq.Document_Types__c != oldDocReq.Document_Types__c ||
            docReq.Other_Documents__c != oldDocReq.Other_Documents__c;
    }

    /**
     * @description Update Document_Types_for_Email_Template__c field
     * @param docReq The document request record to update
     */
    private void updateDocTypeField(Document_Request__c docReq) {
        List<String> allDocumentTypes = new List<String>();

        if (String.isNotBlank(docReq.Document_Types__c)) {
            allDocumentTypes.addAll(docReq.Document_Types__c.split(';'));
        }
        if (String.isNotBlank(docReq.Other_Documents__c)) {
            allDocumentTypes.addAll(docReq.Other_Documents__c.split(','));
        }

        String docTypeHtml = '';
        for (Integer i = 0; i < allDocumentTypes.size(); i++) {
            docTypeHtml += (i + 1) + '. ' + allDocumentTypes[i] + '<br/>';
        }

        docReq.Document_Types_for_Email_Template__c = docTypeHtml;
    }
}

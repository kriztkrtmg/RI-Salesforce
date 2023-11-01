@SuppressWarnings( 'PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.AvoidDeeplyNestedIfStmts' )
public with sharing class RI_Document_Request {
    private List<Document_Request__c> newList;
    private Map<Id, Document_Request__c> oldMap;
    private final String predefinedDocumentType = 'PREDEFINED';
    private final String otherDocumentType = 'OTHER';
    private final String parentType = 'OPPORTUNITY';
    

    public RI_Document_Request(List<Document_Request__c> newList, Map<Id, Document_Request__c> oldMap){
        this.newList = newList;
        this.oldMap = oldMap;
    }

    public void execute(){
        if(Trigger.isAfter && Trigger.isInsert){
            createCalloutToGenerateShortLink();
        }
        if(Trigger.isAfter && Trigger.isUpdate) {
            validateAndSendClientEmail();
        }
        if(Trigger.isBefore) {
            updateDocumentTypesForEmailTemplate();
        }
    }

    private RI_DocumentRequestPayload.DocumentTypes getDocumentTypesForPayload(String productType, List<RI_DocumentRequestPayload.Documents> documents){
        RI_DocumentRequestPayload.DocumentTypes documentTypes = new RI_DocumentRequestPayload.DocumentTypes();
        documentTypes.productType = productType;
        documentTypes.documents = documents;
        return documentTypes;
    }

    private RI_DocumentRequestPayload.Documents getDocuments(String type, List<RI_DocumentRequestPayload.Values> values){
        RI_DocumentRequestPayload.Documents documents = new RI_DocumentRequestPayload.Documents();
        documents.type = type;
        documents.values = values;
        return documents;
    }
    
    private RI_DocumentRequestPayload.Values getValues(String code, string label){
        RI_DocumentRequestPayload.Values values = new RI_DocumentRequestPayload.Values();
        values.code = code;
        values.label = label;
        return values;
    }
    
    /**
     * Create agent for Document request payload
     */
    private RI_DocumentRequestPayload.Agent getAgent(User user){
        RI_DocumentRequestPayload.Agent agent = new RI_DocumentRequestPayload.Agent();
        agent.firstName = user.FirstName;
        agent.lastName = user.LastName;
        agent.email = user.Email;
        agent.phoneNumber = user.Phone;
        agent.avatar = String.isNotBlank(user.MediumPhotoUrl) ? user.MediumPhotoUrl : '';
        return agent;
    }
    
    /**
     * Create contact for Document request payload
     */
    private RI_DocumentRequestPayload.Contact getContact(Account sourceAccount){
        RI_DocumentRequestPayload.Contact contact = new RI_DocumentRequestPayload.Contact();
        contact.firstName = sourceAccount.VRNA__First_Name__c;
        contact.lastName = sourceAccount.VRNA__Last_Name__c;
        contact.email = sourceAccount.VRNA__Email__c;
        contact.phoneNumber = sourceAccount.Phone;
        return contact;
    }

    private List<RI_DocumentRequestPayload.Values> getListOfValuesForOtherType(Document_Request__c docRequest){
        List<RI_DocumentRequestPayload.Values> listOfValuesForOtherType = new List<RI_DocumentRequestPayload.Values>();
        
        if(String.isBlank(docRequest.Other_Documents__c)){
            return listOfValuesForOtherType;
        }
        
        Map<String,String> codeVsLabel = new Map<String,String>();
        List<String> splitedOtherDocuments = new List<String>();
        
        String otherDocuments = docRequest.Other_Documents__c;

        if(otherDocuments.contains(',')){
            splitedOtherDocuments = otherDocuments.split(',');
        } else {
            splitedOtherDocuments.add(otherDocuments);
        }

        for (String otherDoc : splitedOtherDocuments) {
            String formatedValue = otherDoc.trim().toUpperCase().replace(' ', '_');
            if(!codeVsLabel.containsKey(formatedValue)){
                codeVsLabel.put(formatedValue, otherDoc.trim());
            }
        }

        for (String otherDoc : codeVsLabel.keySet()) {
            RI_DocumentRequestPayload.Values values = getValues(otherDoc, codeVsLabel.get(otherDoc));
           	listOfValuesForOtherType.add(values);
        }
        return listOfValuesForOtherType;
    }

    /**
     * Retrieve picklist values and labels for selected document types
     */
    private List<RI_DocumentRequestPayload.Values> getListOfValuesForPredefinedType(Document_Request__c docRequest){
        List<RI_DocumentRequestPayload.Values> listOfValuesForPredefinedType = new List<RI_DocumentRequestPayload.Values>();
        if(String.isBlank(docRequest.Document_Types__c)){
            return listOfValuesForPredefinedType;
        }

        List<String> splittedDocTypes = new List<String>(); 
        String docTypes = docRequest.Document_Types__c;

        if(docTypes.contains(';')){
            splittedDocTypes = docTypes.split(';');
        } else {
            splittedDocTypes.add(docTypes);
        }

        Map<String,String> picklistValueVsLabel = new Map<String,String>();
        for(Schema.PicklistEntry docType : Schema.getGlobalDescribe().get('Document_Request__c').getDescribe().fields.getMap().get('Document_Types__c').getDescribe().getPicklistValues()){
            if(!picklistValueVsLabel.containsKey(docType.getValue())){
                picklistValueVsLabel.put(docType.getValue(), docType.getLabel());
            }
        }

        for (String docType : splittedDocTypes) {
            RI_DocumentRequestPayload.Values values = getValues(docType.trim().toUpperCase().replace(' ', '_'), picklistValueVsLabel.get(docType));
            listOfValuesForPredefinedType.add(values);
        }
        return listOfValuesForPredefinedType;
    }

    /**
     * Method to create callout request to Precis
     */
    private void createCalloutToGenerateShortLink(){
        Map<Id, RI_DocumentRequestPayload> formRequests = new Map<Id, RI_DocumentRequestPayload>();
        List<Document_Request__c> docRequestRecords = new List<Document_Request__c>();
        
        List<Id> userIds = new List<Id>();
        List<Id> policyIds = new List<Id>();
        List<Id> accountIds = new List<Id>();

        for(Document_Request__c docRequest : newList){
            if((String.isNotBlank(docRequest.Document_Types__c) || String.isNotBlank(docRequest.Other_Documents__c)) &&
                docRequest.Policy__c != null){
                   
                   docRequestRecords.add(docRequest);
                   userIds.add(docRequest.OwnerId);
                   policyIds.add(docRequest.Policy__c);
               }
        }

        Map<Id, User> userByUserIds = new Map<Id, User>(RI_UserSelector.getUsersByIds(userIds));

        if (userByUserIds.isEmpty() || policyIds.isEmpty()) {
            return;
        }

        List<VRNA__Policy__c> documentAssociatedPolicies = getAssociatedPolicies(policyIds);

        for(VRNA__Policy__c policy : documentAssociatedPolicies){
            accountIds.add(policy.VRNA__Account__c);
        }

        List<Account> documentAssociatedAccounts = RI_AccountSelector.getAccountsByAccountIds(accountIds);

        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>(documentAssociatedPolicies);
        Map<Id, Account> accountsMap = new Map<Id, Account>(documentAssociatedAccounts);

        for (Document_Request__c docRequest : docRequestRecords) {
            if (userByUserIds.containsKey(docRequest.OwnerId)) {
                VRNA__Policy__c associatedPolicy = policyMap.get(docRequest.Policy__c);
                formRequests.put(docRequest.Id, buildRequestPayloadForCallout(docRequest, userByUserIds.get(docRequest.OwnerId), accountsMap.get(associatedPolicy.VRNA__Account__c)));
            }
        }

        if(formRequests.isEmpty()){
            return;
        }

        if (!Test.isRunningTest()) {
            System.enqueueJob(new RI_DocumentRequestQueueable(formRequests));
        }
    }

    /**
     * Build document request payload to be sent
     */
    private RI_DocumentRequestPayload buildRequestPayloadForCallout(Document_Request__c docRequest, User user, Account associatedAccount){
        List<RI_DocumentRequestPayload.Documents> listOfDocuments = new List<RI_DocumentRequestPayload.Documents>();
        List<RI_DocumentRequestPayload.DocumentTypes> listOfDocumentTypes = new List<RI_DocumentRequestPayload.DocumentTypes>();
        List<RI_DocumentRequestPayload.Values> listOfValuesForPredefinedType = new List<RI_DocumentRequestPayload.Values>();
        List<RI_DocumentRequestPayload.Values> listOfValuesForOtherType = new List<RI_DocumentRequestPayload.Values>();
        
        RI_DocumentRequestPayload.Agent agent = getAgent(user);
        RI_DocumentRequestPayload.Contact contact = getContact(associatedAccount);
        
        listOfValuesForPredefinedType = getListOfValuesForPredefinedType(docRequest);
        
        if(String.isNotBlank(docRequest.Other_Documents__c)){
            listOfValuesForOtherType = getListOfValuesForOtherType(docRequest);
        }
        
        if(!listOfValuesForPredefinedType.isEmpty()){
            RI_DocumentRequestPayload.Documents documents  = getDocuments(predefinedDocumentType, listOfValuesForPredefinedType);
            listOfDocuments.add(documents);
        }
        
        if(!listOfValuesForOtherType.isEmpty()){
            RI_DocumentRequestPayload.Documents documents = getDocuments(otherDocumentType, listOfValuesForOtherType);
            listOfDocuments.add(documents);
        }
        
        listOfDocumentTypes.add(getDocumentTypesForPayload(docRequest.Product_Type__c.toUpperCase(), listOfDocuments));

        RI_DocumentRequestPayload docRequestWrapper = new RI_DocumentRequestPayload();
        docRequestWrapper.type = docRequest.Type__c.toUpperCase();
        docRequestWrapper.agent = agent;
        docRequestWrapper.documentTypes = listOfDocumentTypes;
        docRequestWrapper.contact = contact;
        docRequestWrapper.parentId = docRequest.Policy__c;
        docRequestWrapper.parentType = parentType;
        docRequestWrapper.documentRequestId = docRequest.Id;
        return docRequestWrapper;
    }

    /**
     * Send Document Request Email
     */
    private void sendEmailForDocumentRequest(Map<Id, Account> policyIdVsAccount, Map<Id, Id> accountToContactMap, List<Document_Request__c> updatedDocReqRecords){ 
        try {
            Logger.info('sendEmailForDocumentRequest');
            List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();
            EmailTemplate template = [SELECT Id, Subject, Description, HtmlValue, DeveloperName, Body FROM EmailTemplate WHERE DeveloperName = 'Request_Insurance_Documents' LIMIT 1];

            if (policyIdVsAccount.isEmpty() || updatedDocReqRecords.isEmpty()) {
                return;
            }
            for (Document_Request__c docrequest : updatedDocReqRecords) {
                Account recipientAccount = policyIdVsAccount.get(docrequest.Policy__c);

                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                email.setToAddresses(new String[]{policyIdVsAccount.get(docrequest.Policy__c).VRNA__Email__c});
                email.setTreatTargetObjectAsRecipient(false);
                email.setTargetObjectId(accountToContactMap.get(recipientAccount.Id));
                email.setTemplateId(template.id);
                email.setwhatId(docrequest.id);
                emailList.add(email);
            }
            if (!emailList.isEmpty()) {
                Messaging.sendEmail(emailList);
            }
        
            Logger.saveLog();
        }
        catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
        }
    }


    /**
     * Validate fields and send email containing short url to client
     */
    private void validateAndSendClientEmail() {
        List<Id> policyIds = new List<Id>();
        List<Document_Request__c> updatedDocReqRecords = new List<Document_Request__c>();

        for (Document_Request__c docRequest : newList) {
            if (!oldMap.isEmpty()
                && oldMap.get(docRequest.Id).Status__c != docRequest.Status__c
                && docRequest.Status__c == 'Sent'
                && String.isNotBlank(docRequest.Policy__c) 
                && String.isNotBlank(docRequest.Document_Request_Link__c)) {
                    policyIds.add(docRequest.Policy__c);
                    updatedDocReqRecords.add(docRequest);
                }
        }

        if (policyIds.isEmpty()) {
            return;
        }

        List<Id> accountIds = new List<Id>();
        List<VRNA__Policy__c> associatedPolicies = getAssociatedPolicies(policyIds);
	    for (VRNA__Policy__c policy : associatedPolicies) {
            if(String.isNotBlank(policy.VRNA__Account__c)) {
                accountIds.add(policy.VRNA__Account__c);
            }
       }

        if (accountIds.isEmpty()) {
            return;
        }

        List<Account> associatedAccounts = RI_AccountSelector.getAccountsByAccountIds(accountIds);
        Map<Id, Account> accountsMap = new Map<Id, Account>(associatedAccounts);
        Map<Id, Account> policyIdVsAccount = new Map<Id, Account>();

        List<Contact> contacts = RI_ContactSelector.getContactsByAccountIds(accountIds);
        Map<Id, Id> accountToContactMap = new Map<Id, Id>();

        for(Account acc: associatedAccounts) {
            if(String.isBlank(acc.VRNA__Email__c)) {
                System.debug('Email not found in account '+ acc.Id);
                continue;
            }

            for (Contact con : contacts) {
                if(acc.VRNA__Email__c == con.Email) {
                    accountToContactMap.put(acc.Id, con.Id);
                    break;
                }
            }
        }

        for (VRNA__Policy__c policy : associatedPolicies) {
            policyIdVsAccount.put(policy.Id, accountsMap.get(policy.VRNA__Account__c));
        }
		if (!policyIdVsAccount.isEmpty() && !updatedDocReqRecords.isEmpty()) {
            sendEmailForDocumentRequest(policyIdVsAccount, accountToContactMap, updatedDocReqRecords);
        }
    }

    /**
     * Get policies with account Ids
     */
    private List<VRNA__Policy__c> getAssociatedPolicies(List<Id> policyIds) {
        List<VRNA__Policy__c> policies = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE Id In: policyIds AND VRNA__Account__c != NULL];
        return policies;
    }

    /**
     * Update Document_Types_for_Email_Template__c field based on Document_Types__c and Other_Documents__c
     */
    private void updateDocumentTypesForEmailTemplate() {
        Map<String,String> picklistValueVsLabel = new Map<String,String>();

        for(Schema.PicklistEntry docType : Schema.getGlobalDescribe().get('Document_Request__c').getDescribe().fields.getMap().get('Document_Types__c').getDescribe().getPicklistValues()){
            if(!picklistValueVsLabel.containsKey(docType.getValue())){
                picklistValueVsLabel.put(docType.getValue(), docType.getLabel());
            }
        }

        for(Document_Request__c docReq : newList){
            if(oldMap != null && (docReq.Document_Types__c != oldMap.get(docReq.Id).Document_Types__c || docReq.Other_Documents__c != oldMap.get(docReq.Id).Other_Documents__c)){
                updateDocTypeField(docReq, picklistValueVsLabel);
            }
            if(oldMap == null && (String.isNotBlank(docReq.Document_Types__c) || String.isNotBlank(docReq.Other_Documents__c))){
                updateDocTypeField(docReq, picklistValueVsLabel);
            }
        }
    }

    /**
     * Compare and update individual field when related fields are changed 
     */
    private void updateDocTypeField(Document_Request__c docReq, Map<String,String> picklistValueVsLabel){
        List<String> splittedDocTypes = new List<String>();
        String docTypeHtml = '';
        Integer index = 1;

        if(String.isNotBlank(docReq.Document_Types__c)){
            if(docReq.Document_Types__c.contains(';')){
                splittedDocTypes = docReq.Document_Types__c.split(';');
            } else {
                splittedDocTypes.add(docReq.Document_Types__c);
            }
        }
        splittedDocTypes.addAll(getOtherDocValues(docReq));
        
        for(String docType : splittedDocTypes){
            docTypeHtml = docTypeHtml + String.valueOf(index++) + '. ' + (picklistValueVsLabel.containsKey(docType) ? picklistValueVsLabel.get(docType) : docType) + '.\n';
        }
        docReq.Document_Types_for_Email_Template__c = docTypeHtml;
    }

    /**
     * Evaluate individual document names from comma-separated values in Other_Documents__c
     */
    private List<String> getOtherDocValues(Document_Request__c docReq){
        if(String.isBlank(docReq.Other_Documents__c)){
            return new List<String>();
        }

        Map<String,String> codeVsLabel = new Map<String,String>();
        List<String> splitedOtherDocuments = new List<String>();

        if(docReq.Other_Documents__c.contains(',')){
            splitedOtherDocuments = docReq.Other_Documents__c.split(',');
        } else {
            splitedOtherDocuments.add(docReq.Other_Documents__c);
        }
        
        for (String otherDoc : splitedOtherDocuments) {
            String formatedValue = otherDoc.trim().toUpperCase().replace(' ', '_');
            if(!codeVsLabel.containsKey(formatedValue)){
                codeVsLabel.put(formatedValue, otherDoc.trim());
            }
        }
        return codeVsLabel.values();
        
    }
}
public with sharing class RI_Document_Request {
    public List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
    private List<Document_Request__c> newList;
    private final String predefinedDocumentType = 'PREDEFINED';
    private final String otherDocumentType = 'OTHER';
    private final String parentType = 'OPPORTUNITY';
    

    public RI_Document_Request(List<Document_Request__c> newList){
        this.newList = newList;
    }

    public void execute(){
        if(Trigger.isInsert){
            createCallout();
        }
    }

    private RI_DocumentRequestPayload.DocumentTypes getDocumentTypes(String productType, List<RI_DocumentRequestPayload.Documents> documents){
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
    private RI_DocumentRequestPayload.Contact getContact(Account account){
        RI_DocumentRequestPayload.Contact contact = new RI_DocumentRequestPayload.Contact();
        contact.firstName = account.VRNA__First_Name__c;
        contact.lastName = account.VRNA__Last_Name__c;
        contact.email = account.VRNA__Email__c;
        contact.phoneNumber = account.Phone;
        return contact;
    }
    
    /**
     * Get parent account Ids
     */
    private List<VRNA__Policy__c> getAssociatedPolicies(Set<Id> policyIds) {
        List<VRNA__Policy__c> policies = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE Id In:policyIds];
        return policies;
    }
    
    /**
     * Get contact details in Account from provided account Ids
     */
    private List<Account> getAssociatedAccounts(Set<Id> accountIds) {
        List<Account> accounts = [SELECT Id, VRNA__First_Name__c, VRNA__Middle_Name__c, VRNA__Last_Name__c ,VRNA__Email__c, Phone FROM Account WHERE Id In:accountIds];
        return accounts;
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

        List<String> splitedDocTypes = new List<String>(); 
        String docTypes = docRequest.Document_Types__c;

        if(docTypes.contains(';')){
            splitedDocTypes = docTypes.split(';');
        } else {
            splitedDocTypes.add(docTypes);
        }

        Map<String,String> picklistValueVsLabel = new Map<String,String>();
        for(Schema.PicklistEntry docType : Schema.getGlobalDescribe().get('Document_Request__c').getDescribe().fields.getMap().get('Document_Types__c').getDescribe().getPicklistValues()){
            if(!picklistValueVsLabel.containsKey(docType.getValue())){
                picklistValueVsLabel.put(docType.getValue(), docType.getLabel());
            }
        }

        for (String docType : splitedDocTypes) {
            RI_DocumentRequestPayload.Values values = getValues(docType.trim().toUpperCase().replace(' ', '_'), picklistValueVsLabel.get(docType));
            listOfValuesForPredefinedType.add(values);
        }
        return listOfValuesForPredefinedType;
    }

    /**
     * Method to create callout request to Precis
     */
    private void createCallout(){
        Map<Id, RI_DocumentRequestPayload> formRequests = new Map<Id, RI_DocumentRequestPayload>();
        List<Document_Request__c> docRequestRecords = new List<Document_Request__c>();
        
        List<Id> userIds = new List<Id>();
        Set<Id> policyIds = new Set<Id>();
        Set<Id> accountIds = new Set<Id>();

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

        List<Account> documentAssociatedAccounts = getAssociatedAccounts(accountIds);

        Map<Id, VRNA__Policy__c> policyMap = new Map<Id, VRNA__Policy__c>(documentAssociatedPolicies);
        Map<Id, Account> accountsMap = new Map<Id, Account>(documentAssociatedAccounts);

        for (Document_Request__c docRequest : docRequestRecords) {
            if (userByUserIds.containsKey(docRequest.OwnerId)) {
                VRNA__Policy__c associatedPolicy = policyMap.get(docRequest.Policy__c);
                formRequests.put(docRequest.Id, buildRequest(docRequest, userByUserIds.get(docRequest.OwnerId), accountsMap.get(associatedPolicy.VRNA__Account__c)));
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
    private RI_DocumentRequestPayload buildRequest(Document_Request__c docRequest, User user, Account associatedAccount){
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
        
        listOfDocumentTypes.add(getDocumentTypes(docRequest.Product_Type__c.toUpperCase(), listOfDocuments));
        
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
}
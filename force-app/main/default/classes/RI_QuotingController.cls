@SuppressWarnings( 'PMD.NcssMethodCount, PMD.AvoidDeeplyNestedIfStmts, PMD.EmptyStatementBlock, PMD.CognitiveComplexity, PMD.ExcessivePublicCount, PMD.ExcessiveParameterList' )
public without sharing class RI_QuotingController {
    static final String POLICY_DATA_KEY = 'policyData';
    static final String STATUS_OF_TRANSACTION_KEY = 'statusOfTransaction';
    static final String CARRIER_KEY = 'carriers';
    public static final String ERROR_MESSAGE = 'An error has occured. Please contact the Renegade SalesforceTeam. Please include this Log#: ';
    static final String NO_ACCOUNT_ERROR = 'There is no account associated with this opportunity. Please review the data and retry.';

    @AuraEnabled
    public static List<QuoteRequestWrapper> getQuoteRequests(Id opportunityId){
        List<QuoteRequestWrapper> requests = new List<QuoteRequestWrapper>();
        for(Quote_Request__c qr : RI_QuoteRequestSelector.getRequestsForPolicy(opportunityId)){
            requests.add(new QuoteRequestWrapper(qr));
        }
        return requests;
    }

    @AuraEnabled
    public static OnloadWrapper getOnloadValues(Id policyId) {
        VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c, VRNA__Account__r.Name FROM VRNA__Policy__c WHERE Id =: policyId];
        if( String.isBlank(policy.VRNA__Account__r.Name) ) {
            throw new AuraHandledException(NO_ACCOUNT_ERROR);
        }
        OnloadWrapper returnWrapper = new OnloadWrapper();
        returnWrapper.accName = policy.VRNA__Account__r.Name;
        return returnWrapper;
    }

    @AuraEnabled
    public static void savePolicyEffectiveDate(Id policyId, Date effectiveDate){
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            throw new AuraHandledException('Insufficient permissions to update Policy');
        }
        VRNA__Policy__c updatePolicy = new VRNA__Policy__c(Id = policyId, VRNA__Effective_Date__c = effectiveDate);
        try{
            update updatePolicy;
        } catch( Exception e ) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void saveAddressForOpportunity(Id quoteRequestId, String lobType, AddressPayload dataPayload){
        try {
            if (!Schema.sObjectType.Quote_Request__c.isAccessible() || !Schema.sObjectType.Property__c.isCreateable() || 
                !Schema.sObjectType.Property__c.isUpdateable() || !Schema.sObjectType.Account.isUpdateable()) {
                throw new AuraHandledException('Insufficient permissions to perform this operation');
            }
            
            Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
            Id policyId = quoteRequest.Policy__c;
            Property__c useThisProperty;
            //No existing property, create a new one
            if(String.isBlank(dataPayload.addressData.get('propertyId'))){
                if(lobType == RI_LineOfBusinessType.HOME.name()){
                    String propertyKey = dataPayload.addressData.get('street') + 
                                         dataPayload.addressData.get('postalCode') +
                                         dataPayload.addressData.get('stateCode');
                    propertyKey = propertyKey.replace(' ', '');
                    //Query for duplicate properties for that account
                    List<Property__c> matchingProperties = RI_PropertySelector.getPropertiesForUniqueKey(propertyKey, quoteRequest.Policy__r.VRNA__Account__c);
                    if(!matchingProperties.isEmpty()){
                        //Duplicate Properties found, use the latest updated
                        useThisProperty = matchingProperties[0];
                        populateAddressFieldsOnProp(useThisProperty,  dataPayload.addressData);
                        update useThisProperty; //Update property incase more detail is included in payload
                    }else{
                        useThisProperty = new Property__c();
                        populateAddressFieldsOnProp(useThisProperty,  dataPayload.addressData);
                        useThisProperty.Account__c = quoteRequest.Policy__r.VRNA__Account__c;
                        useThisProperty = RI_PropertyHelper.populatePropertyFromHomeLookup(useThisProperty);
                        insert useThisProperty;
                    }
                    
                    quoteRequest.Property__c = useThisProperty.Id;
                    update quoteRequest;
                }
            } else{
                List<Property__c> properties = RI_PropertySelector.getPropertyByIds(new List<Id>{dataPayload.addressData.get('propertyId')});
                if(!properties.isEmpty()){
                    useThisProperty = properties.get(0);
                }
                //use the existing property id and update the QR
                RI_QuoteRequestHelper.updateQuoteRequestWithPropertyId(quoteRequest.Id, dataPayload.addressData.get('propertyId')); 
            }
            
            if(useThisProperty != null){
                RI_SyncScheduleQueueable scheduleQueue = new RI_SyncScheduleQueueable(policyId, RI_SyncScheduleQueueable.ASSETS_TYPE_PROPERTY, new List<SObject>{useThisProperty});
                System.enqueueJob(scheduleQueue);
            }
            
            if(dataPayload.updatePrimary){
                if (!Schema.sObjectType.Account.isUpdateable()) {
                    throw new AuraHandledException('Insufficient permissions to update Account');
                }
                Account accountRecord = new Account(Id = quoteRequest.Policy__r.VRNA__Account__c);
                accountRecord.ShippingStreet = dataPayload.addressData.get('street');
                accountRecord.ShippingCity = dataPayload.addressData.get('city');
                accountRecord.ShippingStateCode = dataPayload.addressData.get('stateCode');
                accountRecord.ShippingCountryCode = dataPayload.addressData.get('country');
                accountRecord.ShippingPostalCode = dataPayload.addressData.get('postalCode');
                accountRecord.Mailing_County__c = dataPayload.addressData.get('county');
                update accountRecord;
            }
        }catch( DMLException dmle ){
            Logger.error(dmle.getMessage(), dmle);
            Logger.saveLog();
            throw new AuraHandledException(ERROR_MESSAGE + Logger.getTransactionId());
        }
    }

    @AuraEnabled
    public static void createAssetsOnAccount(Id quoteRequestId, String questionCategory, Map<String, List<RI_QuestionWrapper>> formEntries) {
        try {
            Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
            if (formEntries == null || formEntries.isEmpty()) {
                return;
            }
            if (questionCategory == 'SAGE_VEHICLE') {
                // Create Vehicles
                RI_QuotingHelper.saveVehiclesForOpportunity(quoteRequest, formEntries);
            } else if (questionCategory == 'SAGE_DRIVER') {
                // Create Drivers
                RI_QuotingHelper.saveDriversForOpportunity(quoteRequest, formEntries);
            }
        } catch( DMLException dmle ){
            Logger.error(dmle.getMessage(), dmle);
            Logger.saveLog();
            throw new AuraHandledException(ERROR_MESSAGE + Logger.getTransactionId());
        }
    }

    /**
     * Supplies the list of question screens to the front end with order
     */
    @AuraEnabled
    public static Map<String, List<QuestionScreenWrapper>> getQuestionScreensList(Quote_Request__c quoteRequest){
        List<Question_Display_Screen__mdt> questionDisplays = RI_QuestionDisplayScreenSelector.getAllQuestionScreens(quoteRequest);
        Map<String, List<QuestionScreenWrapper>> lobTypeToDisplayCategories = new Map<String, List<QuestionScreenWrapper>>();
        for(Question_Display_Screen__mdt displaySection : questionDisplays){
            if(lobTypeToDisplayCategories.containsKey(displaySection.Lob__c)){
                lobTypeToDisplayCategories.get(displaySection.Lob__c).add( new QuestionScreenWrapper(displaySection) ) ;
            }else{
                List<QuestionScreenWrapper>  wrapperList = new List<QuestionScreenWrapper>{ new QuestionScreenWrapper(displaySection) };
                lobTypeToDisplayCategories.put(displaySection.Lob__c, wrapperList);
            }
        }
        return lobTypeToDisplayCategories;
    }
    
    /**
     * Called first when the quoting flow begins
     */
    @AuraEnabled
    public static Id createQuoteRequest(String lobType, Id opportunityId){
        if (!Schema.sObjectType.Quote_Request__c.isCreateable()) {
            throw new AuraHandledException('Insufficient permissions to create Quote Request');
        }
        Quote_Request__c newQuoteRequest = new Quote_Request__c();
        newQuoteRequest.Line_of_Business_Type__c = lobType;
        newQuoteRequest.Status__c = 'Beginning Quoting';
        newQuoteRequest.Policy__c = opportunityId;
        try{
            insert newQuoteRequest;
        }catch( DMLException dmle ){
            Logger.error(dmle.getMessage(), dmle);
            Logger.saveLog();
            throw new AuraHandledException(ERROR_MESSAGE + Logger.getTransactionId());
        }
        return newQuoteRequest.id;
    }

    @AuraEnabled
    public static Id createOrUpdateQuoteRequest(String quoteRequestId,Quote_Request__c quoteRequest){
        if ((String.isNotBlank(quoteRequestId) && !Schema.sObjectType.Quote_Request__c.isUpdateable()) || 
            (String.isBlank(quoteRequestId) && !Schema.sObjectType.Quote_Request__c.isCreateable())) {
            throw new AuraHandledException('Insufficient permissions to create/update Quote Request');
        }
        try{
            if(String.isNotBlank(quoteRequestId)){
                quoteRequest.Id = quoteRequestId;
                update quoteRequest;
            }else{
                insert quoteRequest;
            }
        }catch( DMLException dmle ){
            Logger.error(dmle.getMessage(), dmle);
            Logger.saveLog();
            throw new AuraHandledException(ERROR_MESSAGE + Logger.getTransactionId());
        }
        return quoteRequest.id;
    }

    /**
     * Called when the quote request is cloned
     */
    @AuraEnabled
    public static Id cloneQuoteRequest(Id requestId){
        if(String.isBlank(requestId)){
            return null;
        }
        if (!Schema.sObjectType.Quote_Request__c.isCreateable()) {
            throw new AuraHandledException('Insufficient permissions to create Quote Request');
        }
        try {
            List<Quote_Request__c> originalQR = RI_QuoteRequestSelector.getRequestById(requestId);
            Quote_Request__c clonedQR = originalQR[0].clone(false, true, false, false);
            clonedQR.Last_Stage__c = 'Carrier Selection';
            clonedQR.Rating_Response__c = ''; //Reset the response
            clonedQR.Transaction_Id__c = '';
            clonedQR.Current_Asset__c = '';
            clonedQR.Is_Cloned__c = true;
            //Removed until pickable html works
            clonedQR.Carrier_Codes__c = '';
            if(String.isNotBlank(clonedQR.JSON_Payload__c)){
                Map<String, Object> payload = (Map<String, Object>)JSON.deserializeUntyped(clonedQR.JSON_Payload__c);
                //Remove the status of transaction portion and carriers portion
                if(payload.containsKey(CARRIER_KEY)) {
                    payload.remove(CARRIER_KEY);
                }
                if(payload.containsKey(POLICY_DATA_KEY)){
                    Map<String, object> policyData = (Map<String, Object>)payload.get(POLICY_DATA_KEY);
                    policyData.remove(STATUS_OF_TRANSACTION_KEY);
                    payload.put(POLICY_DATA_KEY, policyData);
                    clonedQR.JSON_Payload__c = JSON.serialize(payload);
                }
            }
            insert clonedQR;
            return clonedQR.Id;
        }catch(DMLException dmle){
            Logger.error(dmle.getMessage(), dmle);
            Logger.saveLog();
            throw new AuraHandledException(ERROR_MESSAGE + Logger.getTransactionId());
        }
    }

    @AuraEnabled
    public static OnloadWrapper saveCarriersForQuoteRequest(Id quoteRequestId, List<String> carriers, Boolean quickQuote){
        if (!Schema.sObjectType.Quote_Request__c.isUpdateable()) {
            throw new AuraHandledException('Insufficient permissions to update Quote Request');
        }
        try {
            update new Quote_Request__c(
                Id = quoteRequestId, 
                Carrier_Codes__c = String.join(carriers, ','),
                Quick_Quote__c = quickQuote
            );

            return fetchCategory(quoteRequestId);
        }catch( DMLException dmle ){
            Logger.error(dmle.getMessage(), dmle);
            Logger.saveLog();
            throw new AuraHandledException(ERROR_MESSAGE + Logger.getTransactionId());
        }
    }

    @AuraEnabled
    public static OnloadWrapper getCategoryForQuoteRequest(Id quoteRequestId){
        try {
            return fetchCategory(quoteRequestId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    private static OnloadWrapper fetchCategory(Id quoteRequestId){
            Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
            
            Map<String, List<QuestionScreenWrapper>> lobToCategory = getQuestionScreensList(quoteRequest);
            
            OnloadWrapper returnWrapper = new OnloadWrapper();
            returnWrapper.autoCategories = lobToCategory.get('AUTO');
            returnWrapper.homeCategories = lobToCategory.get('HOME');
            returnWrapper.floodCategories = lobToCategory.get('FLOOD');
            return returnWrapper;
    }

    /**
     * Called when the quote request payload needs to be generated and updated, then returning list of questions for
     * next category
     */
    @AuraEnabled
    public static List<RI_QuestionWrapper> saveAndGetQuestionsForCategory(
        Id quoteRequestId,
        String category,
        List<RI_QuestionWrapper> questions
    ){
        for(RI_QuestionWrapper questionWrapper: questions){
            if(questionWrapper.hasFormQuestions && questionWrapper.formEntryMap != null){
                questionWrapper.formEntryMap = null;
                continue;
            }
        }
        Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
        List<RI_QuestionWrapper> finalQuestionList = new List<RI_QuestionWrapper>();
        String submissionPayload = new RI_QuoteSubmissionPayloadGenerator()
                .setQuestions(questions)
                .setQuoteRequest(quoteRequest)
                .setUseExistingPolicyData(true)
                .build();
        quoteRequest.JSON_Payload__c = submissionPayload;
        //Get our questions
        RI_QuestionApiResponse apiResponse = RI_QuestionCalloutService.getQuestionsByCategory(quoteRequest, category);
        List<RI_QuestionWrapper> questionsFromApi = new List<RI_QuestionWrapper>();
        List<Quote_Field_Definition__mdt> fieldDefinitions = RI_QuoteFieldDefinitionSelector.getDefinitionsByCategory(
            RI_LineOfBusinessType.valueOf(quoteRequest.Line_of_Business_Type__c),
            RI_QuestionCategoryType.valueOf(category)
        );
        if(!apiResponse.hasErrored()){  
            //Answer the questions before any nesting/filtering
            List<RI_QuestionWrapper> combinedQuestions = RI_QuotingQuestionHelper.addSalesforceQuestions(quoteRequest, apiResponse.questions, fieldDefinitions);
            //@TODO: Check for Clone issue here
            questionsFromApi = RI_QuotingHelper.prepopulateQuestionWrappers(quoteRequest, category, combinedQuestions, null, new List<RI_QuestionWrapper>());

            //Sort the questions
            //Filter follow up questions out of the main list and attach them to controlling question
            Map<String, List<RI_QuestionWrapper>> controllingToFollowUpQ = new Map<String, List<RI_QuestionWrapper>>();
            List<RI_QuestionWrapper> filteredQuestions = new List<RI_QuestionWrapper>();
            Map<String, RI_QuestionWrapper> allFollowUps = new Map<String, RI_QuestionWrapper>();
            for(RI_QuestionWrapper question : questionsFromApi){
                if(question.controllingQuestions != null && !question.controllingQuestions.isEmpty()){
                    //This question is a follow up and needs to be nested with the controlling question
                    for(String parentID : question.controllingQuestions){
                        //Handle follow up of follow ups first
                        if(allFollowUps.containsKey(parentID)){
                            //nested follow up
                            RI_QuestionWrapper parentFollowUp = allFollowUps.get(parentID);
                            if(parentFollowUp.followUps != null){
                                parentFollowUp.followUps.add(question);
                            }else{
                                parentFollowUp.followUps = new List<RI_QuestionWrapper>{question};
                            }
                        }else{
                            //Collect data on normal follow ups
                            if(controllingToFollowUpQ.containsKey(parentID)){
                                controllingToFollowUpQ.get(parentID).add(question);
                            }else{
                                controllingToFollowUpQ.put(parentID, new List<RI_QuestionWrapper>{question});
                            }
                        }
                    }
                    allFollowUps.put(question.questionId, question);
                    //Don't add follow ups to the main list
                    continue;
                }
                filteredQuestions.add(question);
            }
            if(!controllingToFollowUpQ.isEmpty()){
                for(String parentID : controllingToFollowUpQ.keySet()){
                    for(RI_QuestionWrapper possibleParent : filteredQuestions){
                        if(possibleParent.questionId.equalsIgnoreCase(parentID)){
                            possibleParent.followUps = controllingToFollowUpQ.get(parentID);
                            continue;
                        }
                    }
                }
            }
            finalQuestionList = filteredQuestions;
        }
        if(questions != null && !questions.isEmpty()){
            // Future update call to avoid mixed DML.
            RI_QuoteRequestHelper.updateQuoteRequest(quoteRequest.Id, quoteRequest.JSON_Payload__c, null, null, 'Answering Questions');
        }
        return finalQuestionList;
    }

    @AuraEnabled(cacheable=false)
    public static List<RI_QuestionWrapper> validateAnswers(
        Id quoteRequestId,
        String category,
        List<RI_QuestionWrapper> questionsWithAnswer
    ){

        Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
        
        String submissionPayload = new RI_QuoteSubmissionPayloadGenerator()
                .setQuestions(questionsWithAnswer)
                .setQuoteRequest(quoteRequest)
                .setUseExistingPolicyData(true)
                .build();

        quoteRequest.JSON_Payload__c = submissionPayload;

        List<RI_ValidationFailedMessage> validationFailedMessages =  RI_QuestionCalloutService.validateAnswers(quoteRequest, category);

        if (validationFailedMessages.isEmpty()) {
        return null;
        }

        // Optimize by creating a map for faster lookups
        Map<String, String> validationMessageMap = new Map<String, String>();
        for (RI_ValidationFailedMessage msg : validationFailedMessages) {
            validationMessageMap.put(msg.questionId, msg.errorMessage);
        }

        List<RI_QuestionWrapper> filteredQuestions = filterQuestionWrapper(questionsWithAnswer);

        // Recursive method to set validation messages for questions
        processQuestionValidation(filteredQuestions, validationMessageMap);

        // Check if any validation messages were set
        boolean hasValidationMessages = checkForValidationMessages(filteredQuestions);

        return hasValidationMessages ? filteredQuestions : null;
    }

    /**
     * recursively sets validation error messages for questions and their follow-up questions/sub-questions.
     * It takes a list of questions and a map of validation messages as input, and updates the questions with their corresponding validation error messages.
     * This method is used to propagate validation errors to the relevant questions in the question hierarchy.
     */
    private static void processQuestionValidation(
    List<RI_QuestionWrapper> questions, 
    Map<String, String> validationMessageMap
    ) {
        if (questions == null){
            return;
        } 

        for (RI_QuestionWrapper questionDto : questions) {
            // Check for validation message for the current question
            if (validationMessageMap.containsKey(questionDto.questionId)) {
                questionDto.validationFailedMessage = validationMessageMap.get(questionDto.questionId);
            }

            // Recursively process follow-up questions
            if (questionDto.followUps != null) {
                processQuestionValidation(questionDto.followUps, validationMessageMap);
            }

            // recursively process the form entries too..
            Map<String,List<RI_QuestionWrapper>> multiFormEntriesMap = questionDto.formEntryMap;
            if (multiFormEntriesMap != null) {
                    for(String formEntryNickName: multiFormEntriesMap.keySet()){
                        processQuestionValidation(multiFormEntriesMap.get(formEntryNickName), validationMessageMap);
                    }
                }
            }
    }

    /**
     * This Apex method checks if any question or its follow-up questions/sub-questions have a validation error message.
     * It recursively traverses the question hierarchy and returns true as soon as it finds a non-blank validation error message,
     * otherwise returns false.
     */
    private static boolean checkForValidationMessages(List<RI_QuestionWrapper> questions) {
        if (questions == null){  
            return false;
            }

        for (RI_QuestionWrapper questionDto : questions) {
            // Check current question's validation message
            if (String.isNotBlank(questionDto.validationFailedMessage)) {
                return true;
            }

            // Recursively check follow-up questions
            if (questionDto.followUps != null) {
                if (checkForValidationMessages(questionDto.followUps)) {
                    return true;
                }
            }

            // Recursively check form entries map questions
            Map<String,List<RI_QuestionWrapper>> multiFormEntriesMap = questionDto.formEntryMap;
            if (multiFormEntriesMap != null) {
                for(String formEntryNickName: multiFormEntriesMap.keySet()){
                    if(checkForValidationMessages(multiFormEntriesMap.get(formEntryNickName))){
                        return true;
                    }
                }
            }
        }

        return false;
    }

    /**
     * filters a list of RI_QuestionWrapper objects to remove duplicates based on the questionId field.
     * It handles three cases:
     * Parent questions with follow-ups: only keeps the parent question.
     * Follow-up questions: only keeps the follow-up question if its controlling question is not already in the map.
     * Other questions: only keeps the question if it's not already in the map.
     * The function returns a list of unique RI_QuestionWrapper objects.
     */
    public static List<RI_QuestionWrapper> filterQuestionWrapper(List<RI_QuestionWrapper> source){
        
        Map<String,RI_QuestionWrapper> questionMap = new Map<String,RI_QuestionWrapper>();

        for(RI_QuestionWrapper questionDto: source){

            //case for the parent question for follow up questions...
            if(questionDto.hasFollowUp && questionDto.followUps != null && questionDto.followUps.size()>0){
                if(questionMap.containsKey(questionDto.questionId)){
                    continue;
                }else{
                    questionMap.put(questionDto.questionId,questionDto);
                }

            }
            // case for the follow up questions...
            else if(questionDto.controllingQuestions != null && questionDto.controllingQuestions.size()>0){
                    if(!questionMap.containsKey(questionDto.controllingQuestions[0])){
                        questionMap.put(questionDto.questionId,questionDto);
                    }
            }
            // for other case.
            else{
                if(!questionMap.containsKey(questionDto.questionId)){
                    questionMap.put(questionDto.questionId,questionDto);
                }
            }
        }

        return questionMap.values();
    }

    /**
     * Called when wanting to submit the quote to API: Returns Transaction ID from RnQ api
     */
    @AuraEnabled
    public static String submitQuote(Id quoteRequestId, List<RI_QuestionWrapper> questions){
        Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
            String submissionPayload = new RI_QuoteSubmissionPayloadGenerator()
                                        .setQuestions(questions)
                                        .setQuoteRequest(quoteRequest)
                                        .setUseExistingPolicyData(true)
                                        .setBuildForQuoteSubmission(true)
                                        .build();
            quoteRequest.JSON_Payload__c = submissionPayload;

        String transactionId = RI_QuoteSubmissionCalloutService.submitQuote(quoteRequest);
        RI_QuoteRequestHelper.updateQuoteRequest(quoteRequest.Id, submissionPayload, transactionId, null, 'Quote Submitted');
        //checking and updating effective date here to resolve error - "You have uncommitted work pending. Please commit or rollback before calling out"
        RI_PolicyHelper.checkIfEffectiveDateIsPastThenUpdateToNow(quoteRequest.Policy__c);
        return transactionId;
    }

    /**
    * Called when wanting to get the status on the Quote Transaction Transaction from RnQ api
    */
    @AuraEnabled
    public static List<RI_QuoteSubmissionCalloutService.QuoteStatusResponse> checkQuoteRequestStatus(Id quoteRequestId){
        Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
        // Checking if the TransactionId is populated on the Quote Request. If it's not, return an empty list, and
        // the quotingWizard.js will try again.
        if (String.isBlank(quoteRequest.Transaction_Id__c)) {
            return new List<RI_QuoteSubmissionCalloutService.QuoteStatusResponse>();
        }
        List<RI_QuoteSubmissionCalloutService.QuoteStatusResponse> quoteStatusResponses = RI_QuoteSubmissionCalloutService.getQuoteStatusResults(quoteRequest);

        return quoteStatusResponses;
    }

    /**
     * Called when wanting to get updates on the Transaction from RnQ api
     */
    @AuraEnabled
    public static List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse> getQuoteResultsForTransactionId(Id quoteRequestId, boolean makeCallout, boolean isFinished){
        Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
        if(!makeCallout){
            return (List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse>) //This is silly
                JSON.deserialize(
                    quoteRequest.Rating_Response__c, 
                    List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse>.class //completely unreadable
                );
        }
        List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse> flattenedResponses = RI_QuoteSubmissionCalloutService.getQuoteResult(quoteRequest);
        // Calling future method for setting the Rating_Response__c field
        if(isFinished){
            RI_QuoteRequestHelper.updateQuoteRequest(quoteRequest.Id, null, null, JSON.serialize(flattenedResponses), 'Quote Results Received');
        }
        return flattenedResponses;
    }

    /**
     * Called when Carrier Quotes are selected and Quote Objects are to be created and inserted.
     */
    @AuraEnabled
    public static void saveQuotes(Id quoteRequestId, List<String> selectedCarriers) {
        try {
            Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
            Set<String> carriersSet = new Set<String>(selectedCarriers);
            String quotingStateCode = RI_QuotingPicklistController.extractRatingState(quoteRequest);

            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Policy_Type__c, VRNA__Department__c
                FROM VRNA__Policy__c
                WHERE Id = :quoteRequest.Policy__c
                LIMIT 1
            ];

            Product2 product = [
                SELECT Id,
                    ProductCode
                FROM Product2
                WHERE ProductCode = :quoteRequest.Line_of_Business_Type__c
                LIMIT 1
            ];

            Map<String, Id> quotingCarrierCodeToCarrierAccountMap = new Map<String, Id>();
            List<Carrier_Attribute__c> carrierAttributes = [
                SELECT Id, Carrier__c, Quoting_Carrier_Code__c
                FROM Carrier_Attribute__c
                WHERE Appointed_LOBs__c = :policy.VRNA__Policy_Type__c
                AND State__c = :quotingStateCode
                AND Rater_Available__c = true
                AND Additional_Qualifier_c__c LIKE :('%' + policy.VRNA__Department__c + '%')
                AND Quoting_Carrier_Code__c IN :carriersSet
            ];

            if(!carrierAttributes.isEmpty()) {
                for (Carrier_Attribute__c ca : carrierAttributes) {
                    quotingCarrierCodeToCarrierAccountMap.put(ca.Quoting_Carrier_Code__c, ca.Carrier__c);
                }
            }

            List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse> quoteResultResponses =
                (List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse>) JSON.deserialize(
                    quoteRequest.Rating_Response__c,
                    List<RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse>.class
                );

            List<Proposed_Carrier__c> proposedCarrierToInsert = new List<Proposed_Carrier__c>();
            for (RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse quoteResultResponse : quoteResultResponses) {
                if (carriersSet.contains(quoteResultResponse.carrierCode) &&
                    quoteResultResponse.carrierCode != null
                ) {
                    Proposed_Carrier__c proposedCarrier = RI_QuotingHelper.createProposedCarrier(quoteRequest, quoteResultResponse, quotingCarrierCodeToCarrierAccountMap);
                    proposedCarrierToInsert.add(proposedCarrier);
                }
            }

            if (!proposedCarrierToInsert.isEmpty()) {
                insert proposedCarrierToInsert;
            }

        } catch (Exception e) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static Date getPolicyEffectiveDate(Id policyId){
        Date returnDate = Date.today();
        VRNA__Policy__c policy = [SELECT Id, VRNA__Effective_Date__c FROM VRNA__Policy__c WHERE Id=:policyId];
        if(policy != null && policy.VRNA__Effective_Date__c != null){
            returnDate = policy.VRNA__Effective_Date__c;
        }
        return returnDate;
    }

    @AuraEnabled
    public static Map<String, Object> getPolicyDetails(Id policyId) {
        Map<String, Object> policyInfo = new Map<String, Object>{
            'effectiveDate' => Date.today(),
            'lobType' => null,
            'isEligibleForQuoting' => false
        };

        if (policyId == null) {
            return policyInfo;
        }

        VRNA__Policy__c policy = [SELECT VRNA__Effective_Date__c, VRNA__Policy_Type__c FROM VRNA__Policy__c WHERE Id=:policyId LIMIT 1];

        if (policy != null) {
            if (policy.VRNA__Effective_Date__c != null) {
                policyInfo.put('effectiveDate', policy.VRNA__Effective_Date__c);
            }
            
            String lob = getLineOfBusiness(policy.VRNA__Policy_Type__c);
            if(lob != null) {
                policyInfo.put('lobType', lob);
                policyInfo.put('isEligibleForQuoting', true);
            }
        }

        return policyInfo;
    }

    // Method to get corresponding the Line of Business (LOB) from custom metadata types.
    private static String getLineOfBusiness(String policyType) {
        Quote_Lob_Mapper__mdt quoteLobMapper = null;
        try {
            if(Test.isRunningTest()) {
                quoteLobMapper = RI_TestUtility.createQuoteLobMapper(policyType);
            } else {
                quoteLobMapper = [
                SELECT Line_of_Business__c
                FROM Quote_Lob_Mapper__mdt
                WHERE Policy_Type__c = :policyType
                LIMIT 1];
            }
            return quoteLobMapper != null ? quoteLobMapper.Line_of_Business__c : null;
        } catch (Exception e) {
            Logger.error('Error getting Line of Business: ' + e.getMessage(), e);
            Logger.saveLog();
            return null;
        }
    }

    /**
     * Private Helpers
     */
    static void populateAddressFieldsOnProp(VRNA__PL_Schedule__c prop, Map<String, String> addressData){
        if(String.isBlank(prop.VRNA__Location_PhysicalAddress_CityName__c)){
            prop.VRNA__Location_PhysicalAddress_CityName__c = addressData.get('city');
        }
        if(String.isBlank(prop.VRNA__Location_PhysicalAddress_LineOne__c)){
            prop.VRNA__Location_PhysicalAddress_LineOne__c = addressData.get('street');
        }
        if(String.isBlank(prop.VRNA__Location_PhysicalAddress_StateOrProvince__c)){
            prop.VRNA__Location_PhysicalAddress_StateOrProvince__c = addressData.get('stateCode');
        }
        if(String.isBlank(prop.VRNA__Location_PhysicalAddress_PostalCode__c)){
            prop.VRNA__Location_PhysicalAddress_PostalCode__c = addressData.get('postalCode');
        }
        if(String.isBlank(prop.VRNA__Location_PhysicalAddress_CountyName__c)){
            prop.VRNA__Location_PhysicalAddress_CountyName__c = addressData.get('county');
        }
        
    }
    //@Deprecated
    static void populateAddressFieldsOnProp(Property__c prop, Map<String, String> addressData){
        if(String.isBlank(prop.Property_Street__c)){
            prop.Property_Street__c = addressData.get('street');
        }
        if(String.isBlank(prop.Property_City__c)){
            prop.Property_City__c = addressData.get('city');
        }
        if(String.isBlank(prop.Property_State__c)){
            prop.Property_State__c = addressData.get('stateCode');
        }
        if(String.isBlank(prop.Property_Country__c)){
            prop.Property_Country__c = addressData.get('country');
        }
        if(String.isBlank(prop.Property_Postal_Code__c)){
            prop.Property_Postal_Code__c = addressData.get('postalCode');
        }
        if(String.isBlank(prop.Property_County__c)){
            prop.Property_County__c = addressData.get('county');
        }
        if(prop.Latitude_Longitude__c != null) {
            Decimal latitude = Decimal.valueOf(addressData.get('latitude'));
            prop.Latitude_Longitude__Latitude__s = latitude;
            Decimal longitude = Decimal.valueOf(addressData.get('longitude'));
            prop.Latitude_Longitude__Longitude__s = longitude;
        }
    }

    /**
     * Helper wrappers
     */
    public class OnloadWrapper{
        @AuraEnabled public String accName { get; set; }
        //Doesn't scale well, but JS struggles with maps
        @AuraEnabled public List<QuestionScreenWrapper> autoCategories { get; set; }
        @AuraEnabled public List<QuestionScreenWrapper> homeCategories { get; set; }
        @AuraEnabled public List<QuestionScreenWrapper> floodCategories { get; set; }
    }

    public class QuestionScreenWrapper{
        @AuraEnabled public String apiName{ get; set; }   //Pass to saveAndGetQuestionsForCategory
        @AuraEnabled public String label{ get; set; }     //display this
        @AuraEnabled public Integer priority{ get; set; } //order

        public QuestionScreenWrapper(Question_Display_Screen__mdt displayScreen){
            this.apiName = displayScreen.API_Name__c;
            this.label = displayScreen.MasterLabel;
            this.priority = Integer.valueOf(displayScreen.Priority__c);
        }
    }

    public class AddressPayload{
        @AuraEnabled public Map<String, String> addressData { get; set; }
        @AuraEnabled public Boolean updatePrimary { get; set; }
    }

    public class QuoteRequestWrapper{
        @AuraEnabled public String qrId { get; set; }
        @AuraEnabled public String lobType { get; set; }
        @AuraEnabled public String lastStage { get; set; }
        @AuraEnabled public String assetName { get; set; }
        @AuraEnabled public DateTime lastModDate { get; set; }
        @AuraEnabled public String results { get; set; }
        @AuraEnabled public String resultsClass { get; set; }

        public QuoteRequestWrapper(Quote_Request__c qr){
            this.qrId = qr.Id;
            this.lobType = qr.Line_of_Business_Type__c;
            this.lastStage = qr.Last_Stage__c;
            this.lastModDate = qr.LastModifiedDate;
            this.results = qr.Status__c;
            if(String.isBlank(qr.Rating_Response__c)){
                this.resultsClass = 'slds-hidden';
            }
            if(this.lobType.equalsIgnorecase('HOME')){
                this.assetName = qr?.Property__r?.Property_Street__c;
            }else if(String.isNotBlank(qr.JSON_Payload__c)){
                this.assetName = getAssetName(qr.JSON_Payload__c);
            }
        }

        private String getAssetName(String jsonPayload){
            Map<String, Object> payload = ( Map<String, Object> )JSON.deserializeUntyped(jsonPayload);
            List<Map<String, Object>> drivers = RI_QuotingHelper.getListFromPayload(( Map<String, Object> )payload.get(POLICY_DATA_KEY), 'drivers[0]');
            List<Map<String, Object>> vehicles = RI_QuotingHelper.getListFromPayload(( Map<String, Object> )payload.get(POLICY_DATA_KEY), 'vehicles[0]');
            String assetName = '';
            if(!drivers.isEmpty()){
                for(Map<String, Object> dr : drivers){
                    assetName += 'Driver: ' + dr.get('surname') + ', ' + dr.get('givenName') + '\n';
                }
            }
            if(!vehicles.isEmpty()){
                for(Map<String, Object> ve : vehicles){
                    if(ve.containsKey('vehicleIdentificationNumber')){
                        assetName += 'Vehicle: ' + ve.get('vehicleIdentificationNumber') + '\n';
                    }else if(ve.containsKey('modelYear')){
                        assetName += 'Vehicle: ' + ve.get('modelYear') + ', ' + ve.get('make') + ', ' + ve.get('model') +'\n';
                    }
                }
            }
            return assetName;
        }
    }
}
@SuppressWarnings( 'PMD.NcssMethodCount, PMD.AvoidDeeplyNestedIfStmts, PMD.EmptyStatementBlock, PMD.CognitiveComplexity, PMD.ExcessivePublicCount, PMD.ExcessiveParameterList' )
public without sharing class RI_QuotingQuestionHelper {
    final static Schema.SObjectType VEHICLE_OBJECT_TYPE = Schema.Vehicle__c.SObjectType;
    final static Schema.SObjectType DRIVER_OBJECT_TYPE = Schema.Driver__c.SObjectType;
    /**
     * Called when the questions' choices are api based
     * RI_QuestionWrapper.choicesRequireAPI = true
     */
    @AuraEnabled
    public static List<RI_ChoiceWrapper> getChoicesForQuestionWithAnswers(
            Id quoteRequestId, 
            String questionToGetChoicesFor, 
            List<RI_QuestionWrapper> answeredQuestions
        ){
        Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
        try{
            List<RI_ChoiceWrapper> choicesFromApi = RI_ChoiceCalloutService.getChoicesForQuestion(
                quoteRequest, 
                questionToGetChoicesFor, 
                answeredQuestions
            );
            return choicesFromApi;
        } catch( Exception e ) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            // Returning empty list here for quoteQuestionForm to display input error message.
            return new List<RI_ChoiceWrapper>();
        }
    }

    /**
     * Called when you need to get a set of choices for a typeahead question
     */
    @AuraEnabled
    public static List<RI_ChoiceWrapper> getChoicesForTypeahead(Id quoteRequestId, String questionId, String valueTyped, boolean useCode){
        Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
        List<RI_ChoiceWrapper> filteredChoices = new List<RI_ChoiceWrapper>();
        if(useCode){
            filteredChoices = RI_ChoiceCalloutService.getChoiceForTypeaheadCode(quoteRequest, questionid, valueTyped);
        }else{
            filteredChoices = RI_ChoiceCalloutService.getChoicesForTypeahead(quoteRequest, questionid, valueTyped);
        }
        return filteredChoices;
    }

    /**
     * Called when we have selected an address and we need to get the full details
     */
    @AuraEnabled
    public static Map<String, String> getPlaceDetails(String placeId){
        RI_GoogleApiResponseClasses.GoogleDetailsResponse placeDetails = RI_GoogleApis.getDetailsForPlace(placeId);
        Map<String, String> placeDetailsMap = RI_AddressHelpers.buildGoogleAddressPayload(placeDetails);
        return placeDetailsMap;
    }

    /**
     * Called when a question with hasFollowup = true is answered
     */
    @AuraEnabled
    public static List<RI_QuestionWrapper> getFollowUpQuestion(Id quoteRequestId, String category, List<RI_QuestionWrapper> answeredQuestions, String selectedAssetId, Boolean prefill, List<RI_QuestionWrapper> selectedFormQuestions){
        try{    
            Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
            RI_QuestionApiResponse apiResponse = RI_QuestionCalloutService.getFollowUpQuestions(quoteRequest, answeredQuestions);
            List<RI_QuestionWrapper> followUpQuestions = new List<RI_QuestionWrapper>();
            if( !apiResponse.hasErrored() ) {
                List<Quote_Field_Definition__mdt> fieldDefinitions = RI_QuoteFieldDefinitionSelector.getDefinitionsByCategory(
                    RI_LineOfBusinessType.valueOf(quoteRequest.Line_of_Business_Type__c),
                    RI_QuestionCategoryType.valueOf(category)
                );
                List<RI_QuestionWrapper> combinedQuestions = RI_QuotingQuestionHelper.addSalesforceQuestions(quoteRequest, apiResponse.questions, fieldDefinitions);
                for (RI_QuestionWrapper responseQuestion : combinedQuestions) {
                    if (responseQuestion.category.equalsIgnoreCase(category)) {
                        followUpQuestions.add(responseQuestion);
                    }
                }
            }
            if(prefill){
                return  RI_QuotingHelper.prepopulateQuestionWrappers(quoteRequest, category, followUpQuestions, selectedAssetId, selectedFormQuestions);
            }
            return followUpQuestions;
        } catch( Exception e ) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException(RI_QuotingController.ERROR_MESSAGE + Logger.getTransactionId());
        }
    }

    public static List<RI_QuestionWrapper> addSalesforceQuestions(
        Quote_Request__c qr, 
        List<RI_QuestionWrapper> currentQuestionList,
        List<Quote_Field_Definition__mdt> fieldDefinitions
    ){
        for(Quote_Field_Definition__mdt fieldDefinition : fieldDefinitions){
            if(String.isNotBlank(fieldDefinition.Question_Id__c)){
                for(RI_QuestionWrapper question : currentQuestionList){
                     // If it's a top level form question, we need to go one level deeper to populate the Form Questions
                     if (question.hasFormQuestions) {
                        for (RI_QuestionWrapper formQuestion : question.formQuestions) {
                            if(fieldDefinition.Question_Id__c.contains(',')) {
                                List<String> questionIds = fieldDefinition.Question_Id__c.split(',');
                                if(questionIds.contains(formQuestion.questionId)){
                                    formQuestion.mergeDataFromFieldDefinition(fieldDefinition);
                                }
                            } else {
                                if(fieldDefinition.Question_Id__c.equalsIgnoreCase(formQuestion.questionId)){
                                    formQuestion.mergeDataFromFieldDefinition(fieldDefinition);
                                }
                            }
                        }
                    } else {
                        if(fieldDefinition.Question_Id__c.contains(',')) {
                            List<String> questionIds = fieldDefinition.Question_Id__c.split(',');
                            if(questionIds.contains(question.questionId)){
                                question.mergeDataFromFieldDefinition(fieldDefinition);
                            }
                        } else {    
                            if(fieldDefinition.Question_Id__c.equalsIgnoreCase(question.questionId)){
                                question.mergeDataFromFieldDefinition(fieldDefinition);
                            }
                        }
                    }
                }
            }else{
                currentQuestionList.add(new RI_QuestionWrapper(fieldDefinition));
            }
        }
        return currentQuestionList;
    }

    @AuraEnabled
    public static List<PopulatedQuestionWrapper> fetchSavedAssetQuestions(RI_QuestionRequestWrapper questionRequestWrapper){
        Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(questionRequestWrapper.quoteRequestId)[0];
        List<sObject> assets = new List<sObject>();
        List<Id> assetIds = new List<Id>();
        Id accountId = quoteRequest.Policy__r.VRNA__Account__c;
        RI_LineOfBusinessType lob = RI_LineOfBusinessType.valueOf(quoteRequest.Line_of_Business_Type__c);
        Schema.SObjectType objectType;
        String questionCategory = questionRequestWrapper.questionCategory;
        RI_QuestionCategoryType categoryType = RI_QuestionCategoryType.valueOf(questionCategory);
        if(RI_QuestionCategoryType.SAGE_VEHICLE == categoryType){
            List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(lob, RI_QuestionCategoryType.SAGE_VEHICLE);
            assets = RI_VehicleSelector.getVehiclesForAccount(sfFields, accountId);
            objectType = VEHICLE_OBJECT_TYPE;
            if(quoteRequest.Vehicles__c != null){
                assetIds.addAll(quoteRequest.Vehicles__c.split(','));
            }
        } else if(RI_QuestionCategoryType.SAGE_DRIVER == categoryType){
            List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(lob, RI_QuestionCategoryType.SAGE_DRIVER);
            assets = RI_DriverSelector.getDriversForAccount(sfFields, accountId);
            objectType = DRIVER_OBJECT_TYPE;
            if(quoteRequest.Drivers__c != null){
                assetIds.addAll(quoteRequest.Drivers__c.split(','));
            }
        }
        List<PopulatedQuestionWrapper> questionWrappers = new List<PopulatedQuestionWrapper>();
        String assetType = questionRequestWrapper.assetType;
        SObject selectedAsset;
        for(SObject asset : assets){
            if(assetIds.contains(asset.Id)){
                if(assetType == 'Accident_Violation') {
                    if(questionRequestWrapper.selectedAssetId == String.valueOf(asset.get('Name'))) {
                        selectedAsset = asset;
                        break;
                    }
                } else {
                    List<RI_QuestionWrapper> questionsCopy = copyList(questionRequestWrapper.questions);
                    fillupAnswerToQuestions(asset, questionsCopy);
                    List<RI_QuestionWrapper> collectedQuestions = getQuestionForCard(quoteRequest, asset, questionCategory, questionsCopy, new Map<String, Object>());

                    PopulatedQuestionWrapper wrapper = new PopulatedQuestionWrapper();
                    if(objectType == DRIVER_OBJECT_TYPE) {
                        wrapper.nickname = String.valueOf(asset.get('Name'));
                    } else {
                        wrapper.nickname = asset.Id;
                    }
                    wrapper.displayName = getAssetName(asset);
                    wrapper.questions = collectedQuestions;
                    questionWrappers.add(wrapper);
                }
            }
        }
        if(assetType == 'Accident_Violation') {
            RI_QuestionRequestWrapper.ProcessedRequestWrapper requestWrapper = questionRequestWrapper.getProcessedRequestWrapper(quoteRequest);
            requestWrapper.selectedAsset = selectedAsset;
            requestWrapper.questionWrappers = questionWrappers;
            addAccidentViolationToQuestionWrapper(requestWrapper);
        }
        return questionWrappers;
    }

    private static void addAccidentViolationToQuestionWrapper(RI_QuestionRequestWrapper.ProcessedRequestWrapper requestWrapper) {
        List<Map<String,Object>> accidentViolations = new List<Map<String,Object>>();
        if(requestWrapper.formEntries != null && !requestWrapper.formEntries.isEmpty()) {
            setEntriesToAnswerMap(accidentViolations, requestWrapper.formEntries);
        }
        if(accidentViolations.isEmpty() && requestWrapper.selectedAsset != null) {
            accidentViolations = RI_QuotingHelper.getAccidentViolationFromPolicy(requestWrapper.quoteRequest, getAssetName(requestWrapper.selectedAsset));
        }
        requestWrapper.accidentViolations = accidentViolations;
        addViolationToWrapper(requestWrapper);
    }

    private static void addViolationToWrapper(RI_QuestionRequestWrapper.ProcessedRequestWrapper requestWrapper) {
        Integer index = 1;
        for(Map<String,Object> accidentViolation : requestWrapper.accidentViolations) {
            List<RI_QuestionWrapper> questionsCopy = copyList(requestWrapper.questions);
            fillupAnswerToQuestions(accidentViolation, questionsCopy);
            List<RI_QuestionWrapper> collectedQuestions = getQuestionForCard(requestWrapper.quoteRequest, requestWrapper.selectedAsset, requestWrapper.questionCategory, questionsCopy, accidentViolation);

            PopulatedQuestionWrapper wrapper = new PopulatedQuestionWrapper();
            wrapper.nickname = String.valueOf(index);
            wrapper.displayName = 'Violation#' + String.valueOf(index);
            wrapper.questions = collectedQuestions;
            requestWrapper.questionWrappers.add(wrapper);
            index += 1;
        }
    }

    private static List<RI_QuestionWrapper> copyList(List<RI_QuestionWrapper> questions) {
        List<RI_QuestionWrapper> targetList = new List<RI_QuestionWrapper>();
        for(RI_QuestionWrapper question : questions){
            RI_QuestionWrapper clonedQuestion = question.clone(); 
            targetList.add(clonedQuestion);
        }
        return targetList;
    }

    private static List<RI_QuestionWrapper> getQuestionForCard(Quote_Request__c quoteRequest, SObject asset, String questionCategory, List<RI_QuestionWrapper> questions, Map<String,Object> accidentViolation){
        List<RI_QuestionWrapper> collectedQuestions = new List<RI_QuestionWrapper>();
        List<RI_QuestionWrapper> hasFollowupQuestions = new List<RI_QuestionWrapper>();
        for(RI_QuestionWrapper question : questions){
            collectedQuestions.add(question);
            if(question.answer != null && question.hasFollowUp) {
                hasFollowupQuestions.add(question);
            }
            if(question.hasFormQuestions && question.questionId == 'SAGE_PLAUTO_00018') {
                List<Map<String,Object>> accidentViolations = RI_QuotingHelper.getAccidentViolationFromPolicy(quoteRequest, getAssetName(asset));
                List<List<RI_QuestionWrapper>> entriesQuestion = new List<List<RI_QuestionWrapper>>();
                for(Map<String,Object> violation : accidentViolations) {
                    List<RI_QuestionWrapper> questionsCopy = copyList(question.formQuestions);
                    fillupAnswerToQuestions(violation, questionsCopy);
                    List<RI_QuestionWrapper> formCollectedQuestions = getQuestionForCard(quoteRequest, asset, questionCategory, questionsCopy, violation);
                    entriesQuestion.add(formCollectedQuestions);
                }
                question.formEntries = entriesQuestion;
            }
        }
        if(!hasFollowupQuestions.isEmpty()) {
            List<RI_QuestionWrapper> followupQuestions = getFollowUpQuestion(quoteRequest.Id, questionCategory, hasFollowupQuestions, asset != null ? asset.Id : null, false, new List<RI_QuestionWrapper>());
            fillupAnswerToQuestions(asset, followupQuestions);
            fillupAnswerToQuestions(accidentViolation, followupQuestions);
            collectedQuestions.addAll(getQuestionForCard(quoteRequest, asset, questionCategory, followupQuestions, accidentViolation));
        }
        return collectedQuestions;
    }

    @AuraEnabled
    public static PopulatedQuestionWrapper populateQuestionsWithAsset(Id quoteRequestId, String assetId, List<RI_QuestionWrapper> questions){
        try {
            Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
            sObject asset = getAssetByAssetId(quoteRequest, assetId);
            String assetName = getAssetName(asset);
            fillupAnswerToQuestions(asset, questions);
            PopulatedQuestionWrapper payload = new PopulatedQuestionWrapper();
            if(asset.Id.getSobjectType() == DRIVER_OBJECT_TYPE) {
                payload.nickname = String.valueOf(asset.get('Name'));
            } else {
                payload.nickname = asset.Id;
            }
            payload.displayName = assetName;
            payload.questions = questions;
            return payload;
        } catch (Exception e) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException(RI_QuotingController.ERROR_MESSAGE + Logger.getTransactionId());
        }
    }

    @AuraEnabled
    public static String getFirstQuestionHeaderApi(String lob, Boolean quickQuote) {
        Question_Display_Screen__mdt headerInfo = null;
        try {
            if(Test.isRunningTest()) {
                headerInfo = RI_TestUtility.createQuestionDisplayHeader(lob, quickQuote);
            } else {
                headerInfo = [
                    SELECT API_Name__c, Lob__c, Priority__c, Quick_Quote__c
                    FROM Question_Display_Screen__mdt
                    WHERE Lob__c = :lob AND Quick_Quote__c = :quickQuote
                    ORDER BY Priority__c LIMIT 1];
            }
            return headerInfo != null ? headerInfo.API_Name__c : null;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }


    public static SObject getAssetByAssetId(Quote_Request__c quoteRequest, String assetId) {
        if(assetId != null && assetId instanceof Id) {
            sObject asset;
            Id tempAssetId = Id.valueOf(assetId);
            Schema.SObjectType idType = tempAssetId.getSobjectType();
            RI_LineOfBusinessType lob = RI_LineOfBusinessType.valueOf(quoteRequest.Line_of_Business_Type__c);
            if(idType == VEHICLE_OBJECT_TYPE){
                List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(lob, RI_QuestionCategoryType.SAGE_VEHICLE);
                asset = RI_VehicleSelector.getVehicleById(sfFields, assetId)[0];
            }else if(idType == DRIVER_OBJECT_TYPE){
                List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(lob, RI_QuestionCategoryType.SAGE_DRIVER);
                asset = RI_DriverSelector.getDriverById(sfFields, assetId)[0];
            }
            return asset;        
        }
        return null;
    }

    private static String getAssetName(SObject asset) {
        String assetName = '';
        if(asset != null) {
            Schema.SObjectType idType = asset.Id.getSobjectType();
            if(idType == VEHICLE_OBJECT_TYPE){
                assetName = 'Vehicle ID: ' + asset.Id;
                if(asset.get('Make__c') != null){
                    assetName = asset.get('Year__c') +', '+ asset.get('Make__c') +', '+ asset.get('Model__c');
                }else if(asset.get('VIN__c') != null){
                    assetName = 'VIN: ' + asset.get('VIN__c'); 
                }
            }else if(idType == DRIVER_OBJECT_TYPE){
                assetName = 'Driver ID: ' + asset.Id;
                String firstName = String.valueOf(asset.get('First_Name__c'));
                String lastName = String.valueOf(asset.get('Last_Name__c'));
                String driverName = String.valueOf(asset.get('Name'));
                if(String.isNotBlank(firstName) && String.isNotBlank(lastName)){ 
                    assetName = lastName + ', ' + firstName;
                }else if(String.isNotBlank(driverName)){
                    String[] splitName = driverName.split(' ');
                    if(splitName.size() == 1){
                        assetName = driverName;
                    }else{
                        String lastComponent = splitName.remove(splitName.size() - 1); //Grab what we expect to be the last name
                        assetName =  lastComponent + ', ' + String.join(splitName, ' '); //Put everything back together
                    }
                }
            }
        }
        return assetName;
    }

    public static void fillupAnswerToQuestions(SObject asset, List<RI_QuestionWrapper> questions) {
        if(asset != null){
            for(RI_QuestionWrapper currentQuestion : questions){
                if(currentQuestion.questionId == 'SAGEPL0012'){
                    //Follow up question for vehicle only
                    currentQuestion.answer = asset.get('VIN__c') != null ? 'VIN' : 'YEAR_MAKE_MODEL';
                }
                Object value = currentQuestion.sfObjectFieldSource != null ? asset.get(currentQuestion.sfObjectFieldSource) : null;
                if(value == null){
                    //No data from first field, try second
                    value = currentQuestion.secondaryFieldSource != null ? asset.get(currentQuestion.secondaryFieldSource) : null;
                }
                if(value != null){
                    if(currentQuestion.inputType == 'address'){
                        value = RI_AddressHelpers.pullAddressFromObjectWithPrefix(asset, currentQuestion.addressPrefix);
                    }else if(value != null){
                        //Value is not null and not an address, attempt to convert it.
                        value = RI_QuotingHelper.convertValueByType(currentQuestion.inputType, value);
                    }
                    //Finally set our non-null, converted value to the question's answer
                    currentQuestion.answer = value;
                }
            }
        }
    }

    private static void setEntriesToAnswerMap(List<Map<String,Object>> formAnswerMap, List<List<RI_QuestionWrapper>> formEntries) {
        for(List<RI_QuestionWrapper> questions : formEntries) {
            Map<String,Object> answerMap = new Map<String,Object>();
            for(RI_QuestionWrapper question : questions) {
                String acordPath = question.acordPath;
                String fieldName = acordPath.substringAfterLast('.');
                answerMap.put(fieldName, question.answer);
            }
            formAnswerMap.add(answerMap);
        }
    }

    public static void fillupAnswerToQuestions(Map<String, Object> answerMap, List<RI_QuestionWrapper> questions) {
        if(answerMap != null && !answerMap.isEmpty()) {
            for(RI_QuestionWrapper question : questions) {
                String acordPath = question.acordPath;
                String fieldName = acordPath.substringAfterLast('.');
                Object answer = answerMap.get(fieldName);
                question.answer = answer;
            }
        }
    }

    public class PopulatedQuestionWrapper{
        @AuraEnabled public String nickname { get; set; }
        @AuraEnabled public String displayName { get; set; }
        @AuraEnabled public List<RI_QuestionWrapper> questions { get; set; }
    }
}
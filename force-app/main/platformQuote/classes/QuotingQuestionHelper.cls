@SuppressWarnings( 'PMD.NcssMethodCount, PMD.AvoidDeeplyNestedIfStmts, PMD.EmptyStatementBlock, PMD.CognitiveComplexity, PMD.ExcessivePublicCount, PMD.ExcessiveParameterList' )
public without sharing class QuotingQuestionHelper {
    final static Schema.SObjectType VEHICLE_OBJECT_TYPE = Schema.Vehicle__c.SObjectType;
    final static Schema.SObjectType DRIVER_OBJECT_TYPE = Schema.Driver__c.SObjectType;
    /**
     * Called when the questions' choices are api based
     * QuestionWrapper.choicesRequireAPI = true
     */
    @AuraEnabled
    public static List<ChoiceWrapper> getChoicesForQuestionWithAnswers(
            Id quoteRequestId, 
            String questionToGetChoicesFor, 
            List<QuestionWrapper> answeredQuestions
        ){
        Quote_Request__c quoteRequest = QuoteRequestSelector.getRequestById(quoteRequestId)[0];
        try{
            List<ChoiceWrapper> choicesFromApi = ChoiceCalloutService.getChoicesForQuestion(
                quoteRequest, 
                questionToGetChoicesFor, 
                answeredQuestions
            );
            return choicesFromApi;
        } catch( Exception e ) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            // Returning empty list here for quoteQuestionForm to display input error message.
            return new List<ChoiceWrapper>();
        }
    }

    /**
     * Called when you need to get a set of choices for a typeahead question
     */
    @AuraEnabled
    public static List<ChoiceWrapper> getChoicesForTypeahead(Id quoteRequestId, String questionId, String valueTyped, boolean useCode){
        Quote_Request__c quoteRequest = QuoteRequestSelector.getRequestById(quoteRequestId)[0];
        List<ChoiceWrapper> filteredChoices = new List<ChoiceWrapper>();
        if(useCode){
            filteredChoices = ChoiceCalloutService.getChoiceForTypeaheadCode(quoteRequest, questionid, valueTyped);
        }else{
            filteredChoices = ChoiceCalloutService.getChoicesForTypeahead(quoteRequest, questionid, valueTyped);
        }
        return filteredChoices;
    }

    /**
     * Called when we have selected an address and we need to get the full details
     */
    @AuraEnabled
    public static Map<String, String> getPlaceDetails(String placeId){
        GoogleApiResponseClasses.GoogleDetailsResponse placeDetails = GoogleApis.getDetailsForPlace(placeId);
        Map<String, String> placeDetailsMap = AddressHelpers.buildGoogleAddressPayload(placeDetails);
        return placeDetailsMap;
    }

    /**
     * Called when a question with hasFollowup = true is answered
     */
    @AuraEnabled
    public static List<QuestionWrapper> getFollowUpQuestion(Id quoteRequestId, String category, List<QuestionWrapper> answeredQuestions, String selectedAssetId, Boolean prefill, List<QuestionWrapper> selectedFormQuestions){
        try{    
            Quote_Request__c quoteRequest = QuoteRequestSelector.getRequestById(quoteRequestId)[0];
            QuestionApiResponse apiResponse = QuestionCalloutService.getFollowUpQuestions(quoteRequest, answeredQuestions);
            List<QuestionWrapper> followUpQuestions = new List<QuestionWrapper>();
            if( !apiResponse.hasErrored() ) {
                List<Quote_Field_Definition__mdt> fieldDefinitions = QuoteFieldDefinitionSelector.getDefinitionsByCategory(
                    LineOfBusinessType.valueOf(quoteRequest.Line_of_Business_Type__c),
                    QuestionCategoryType.valueOf(category)
                );
                List<QuestionWrapper> combinedQuestions = QuotingQuestionHelper.addSalesforceQuestions(quoteRequest, apiResponse.questions, fieldDefinitions);
                for (QuestionWrapper responseQuestion : combinedQuestions) {
                    if (responseQuestion.category.equalsIgnoreCase(category)) {
                        followUpQuestions.add(responseQuestion);
                    }
                }
            }
            if(prefill){
                return  QuotingHelper.prepopulateQuestionWrappers(quoteRequest, category, followUpQuestions, selectedAssetId, selectedFormQuestions);
            }
            return followUpQuestions;
        } catch( Exception e ) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException(QuotingController.ERROR_MESSAGE + Logger.getTransactionId());
        }
    }

    public static List<QuestionWrapper> addSalesforceQuestions(
        Quote_Request__c qr, 
        List<QuestionWrapper> currentQuestionList,
        List<Quote_Field_Definition__mdt> fieldDefinitions
    ){
        for(Quote_Field_Definition__mdt fieldDefinition : fieldDefinitions){
            if(String.isNotBlank(fieldDefinition.Question_Id__c)){
                for(QuestionWrapper question : currentQuestionList){
                     // If it's a top level form question, we need to go one level deeper to populate the Form Questions
                     if (question.hasFormQuestions) {
                        for (QuestionWrapper formQuestion : question.formQuestions) {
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
                currentQuestionList.add(new QuestionWrapper(fieldDefinition));
            }
        }
        return currentQuestionList;
    }

    @AuraEnabled
    public static List<PopulatedQuestionWrapper> fetchSavedAssetQuestions(QuestionRequestWrapper questionRequestWrapper){
        Quote_Request__c quoteRequest = QuoteRequestSelector.getRequestById(questionRequestWrapper.quoteRequestId)[0];
        List<sObject> assets = new List<sObject>();
        List<Id> assetIds = new List<Id>();
        Id accountId = quoteRequest.Policy__r.VRNA__Account__c;
        LineOfBusinessType lob = LineOfBusinessType.valueOf(quoteRequest.Line_of_Business_Type__c);
        Schema.SObjectType objectType;
        String questionCategory = questionRequestWrapper.questionCategory;
        QuestionCategoryType categoryType = QuestionCategoryType.valueOf(questionCategory);
        if(QuestionCategoryType.SAGE_VEHICLE == categoryType){
            List<String> sfFields = QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(lob, QuestionCategoryType.SAGE_VEHICLE);
            assets = VehicleSelector.getVehiclesForAccount(sfFields, accountId);
            objectType = VEHICLE_OBJECT_TYPE;
            if(quoteRequest.Vehicles__c != null){
                assetIds.addAll(quoteRequest.Vehicles__c.split(','));
            }
        } else if(QuestionCategoryType.SAGE_DRIVER == categoryType){
            List<String> sfFields = QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(lob, QuestionCategoryType.SAGE_DRIVER);
            assets = DriverSelector.getDriversForAccount(sfFields, accountId);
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
                    List<QuestionWrapper> questionsCopy = copyList(questionRequestWrapper.questions);
                    fillupAnswerToQuestions(asset, questionsCopy);
                    List<QuestionWrapper> collectedQuestions = getQuestionForCard(quoteRequest, asset, questionCategory, questionsCopy, new Map<String, Object>());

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
            QuestionRequestWrapper.ProcessedRequestWrapper requestWrapper = questionRequestWrapper.getProcessedRequestWrapper(quoteRequest);
            requestWrapper.selectedAsset = selectedAsset;
            requestWrapper.questionWrappers = questionWrappers;
            addAccidentViolationToQuestionWrapper(requestWrapper);
        }
        return questionWrappers;
    }

    private static void addAccidentViolationToQuestionWrapper(QuestionRequestWrapper.ProcessedRequestWrapper requestWrapper) {
        List<Map<String,Object>> accidentViolations = new List<Map<String,Object>>();
        if(requestWrapper.formEntries != null && !requestWrapper.formEntries.isEmpty()) {
            setEntriesToAnswerMap(accidentViolations, requestWrapper.formEntries);
        }
        if(accidentViolations.isEmpty() && requestWrapper.selectedAsset != null) {
            accidentViolations = QuotingHelper.getAccidentViolationFromPolicy(requestWrapper.quoteRequest, getAssetName(requestWrapper.selectedAsset));
        }
        requestWrapper.accidentViolations = accidentViolations;
        addViolationToWrapper(requestWrapper);
    }

    private static void addViolationToWrapper(QuestionRequestWrapper.ProcessedRequestWrapper requestWrapper) {
        Integer index = 1;
        for(Map<String,Object> accidentViolation : requestWrapper.accidentViolations) {
            List<QuestionWrapper> questionsCopy = copyList(requestWrapper.questions);
            fillupAnswerToQuestions(accidentViolation, questionsCopy);
            List<QuestionWrapper> collectedQuestions = getQuestionForCard(requestWrapper.quoteRequest, requestWrapper.selectedAsset, requestWrapper.questionCategory, questionsCopy, accidentViolation);

            PopulatedQuestionWrapper wrapper = new PopulatedQuestionWrapper();
            wrapper.nickname = String.valueOf(index);
            wrapper.displayName = 'Violation#' + String.valueOf(index);
            wrapper.questions = collectedQuestions;
            requestWrapper.questionWrappers.add(wrapper);
            index += 1;
        }
    }

    private static List<QuestionWrapper> copyList(List<QuestionWrapper> questions) {
        List<QuestionWrapper> targetList = new List<QuestionWrapper>();
        for(QuestionWrapper question : questions){
            QuestionWrapper clonedQuestion = question.clone(); 
            targetList.add(clonedQuestion);
        }
        return targetList;
    }

    private static List<QuestionWrapper> getQuestionForCard(Quote_Request__c quoteRequest, SObject asset, String questionCategory, List<QuestionWrapper> questions, Map<String,Object> accidentViolation){
        List<QuestionWrapper> collectedQuestions = new List<QuestionWrapper>();
        List<QuestionWrapper> hasFollowupQuestions = new List<QuestionWrapper>();
        for(QuestionWrapper question : questions){
            collectedQuestions.add(question);
            if(question.answer != null && question.hasFollowUp) {
                hasFollowupQuestions.add(question);
            }
            if(question.hasFormQuestions && question.questionId == 'SAGE_PLAUTO_00018') {
                List<Map<String,Object>> accidentViolations = QuotingHelper.getAccidentViolationFromPolicy(quoteRequest, getAssetName(asset));
                List<List<QuestionWrapper>> entriesQuestion = new List<List<QuestionWrapper>>();
                for(Map<String,Object> violation : accidentViolations) {
                    List<QuestionWrapper> questionsCopy = copyList(question.formQuestions);
                    fillupAnswerToQuestions(violation, questionsCopy);
                    List<QuestionWrapper> formCollectedQuestions = getQuestionForCard(quoteRequest, asset, questionCategory, questionsCopy, violation);
                    entriesQuestion.add(formCollectedQuestions);
                }
                question.formEntries = entriesQuestion;
            }
        }
        if(!hasFollowupQuestions.isEmpty()) {
            List<QuestionWrapper> followupQuestions = getFollowUpQuestion(quoteRequest.Id, questionCategory, hasFollowupQuestions, asset != null ? asset.Id : null, false, new List<QuestionWrapper>());
            fillupAnswerToQuestions(asset, followupQuestions);
            fillupAnswerToQuestions(accidentViolation, followupQuestions);
            collectedQuestions.addAll(getQuestionForCard(quoteRequest, asset, questionCategory, followupQuestions, accidentViolation));
        }
        return collectedQuestions;
    }

    @AuraEnabled
    public static PopulatedQuestionWrapper populateQuestionsWithAsset(Id quoteRequestId, String assetId, List<QuestionWrapper> questions){
        try {
            Quote_Request__c quoteRequest = QuoteRequestSelector.getRequestById(quoteRequestId)[0];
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
            throw new AuraHandledException(QuotingController.ERROR_MESSAGE + Logger.getTransactionId());
        }
    }

    public static SObject getAssetByAssetId(Quote_Request__c quoteRequest, String assetId) {
        if(assetId != null && assetId instanceof Id) {
            sObject asset;
            Id tempAssetId = Id.valueOf(assetId);
            Schema.SObjectType idType = tempAssetId.getSobjectType();
            LineOfBusinessType lob = LineOfBusinessType.valueOf(quoteRequest.Line_of_Business_Type__c);
            if(idType == VEHICLE_OBJECT_TYPE){
                List<String> sfFields = QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(lob, QuestionCategoryType.SAGE_VEHICLE);
                asset = VehicleSelector.getVehicleById(sfFields, assetId)[0];
            }else if(idType == DRIVER_OBJECT_TYPE){
                List<String> sfFields = QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(lob, QuestionCategoryType.SAGE_DRIVER);
                asset = DriverSelector.getDriverById(sfFields, assetId)[0];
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

    public static void fillupAnswerToQuestions(SObject asset, List<QuestionWrapper> questions) {
        if(asset != null){
            for(QuestionWrapper currentQuestion : questions){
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
                        value = AddressHelpers.pullAddressFromObjectWithPrefix(asset, currentQuestion.addressPrefix);
                    }else if(value != null){
                        //Value is not null and not an address, attempt to convert it.
                        value = QuotingHelper.convertValueByType(currentQuestion.inputType, value);
                    }
                    //Finally set our non-null, converted value to the question's answer
                    currentQuestion.answer = value;
                }
            }
        }
    }

    private static void setEntriesToAnswerMap(List<Map<String,Object>> formAnswerMap, List<List<QuestionWrapper>> formEntries) {
        for(List<QuestionWrapper> questions : formEntries) {
            Map<String,Object> answerMap = new Map<String,Object>();
            for(QuestionWrapper question : questions) {
                String acordPath = question.acordPath;
                String fieldName = acordPath.substringAfterLast('.');
                answerMap.put(fieldName, question.answer);
            }
            formAnswerMap.add(answerMap);
        }
    }

    public static void fillupAnswerToQuestions(Map<String, Object> answerMap, List<QuestionWrapper> questions) {
        if(answerMap != null && !answerMap.isEmpty()) {
            for(QuestionWrapper question : questions) {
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
        @AuraEnabled public List<QuestionWrapper> questions { get; set; }
    }
}
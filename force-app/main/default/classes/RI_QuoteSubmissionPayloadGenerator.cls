@SuppressWarnings( 'PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.AvoidDeeplyNestedIfStmts' )
public class RI_QuoteSubmissionPayloadGenerator {
    final static String POLICY_DATA_KEY = 'policyData';
    final static String ADDRESS_KEY = 'address';
    final static String CARRIER_KEY = 'carriers';
    final static String STATUS_TRANSACTION_KEY = 'statusOfTransaction';
    final static String MAILING_ADDRESS_TYPE_CODE = 'MAILING_ADDRESS';
    final static Map<String, String> QUESTION_PATH_TO_NODE_NAME = new Map<String, String>{
        'addDriver' => 'drivers',
        'addVehicle' => 'vehicles',
        'addAccidentViolation' => 'accidentViolations'
    };
    final static List<String> NODE_NAMES_FOR_IDS = new List<String>{
        'vehicles',
        'drivers'
    };

    Map<String, Object> objectPayload;
    List<RI_QuestionWrapper> questions;
    Quote_Request__c quoteRequest;
    Boolean useExistingPolicyData = false;
    Boolean finalBuildForQuoteSubmission = false;

    public RI_QuoteSubmissionPayloadGenerator(){
        objectPayload = new Map<String, Object>();
    }

    public RI_QuoteSubmissionPayloadGenerator setQuestions(List<RI_QuestionWrapper> questionData){
        if (questionData != null) {
            this.questions = questionData;
        } else {
            this.questions = new List<RI_QuestionWrapper>();
        }
        return this;
    }

    public RI_QuoteSubmissionPayloadGenerator setQuoteRequest(Quote_Request__c request){
        this.quoteRequest = request;
        return this;
    }

    public RI_QuoteSubmissionPayloadGenerator setUseExistingPolicyData(Boolean value){
        this.useExistingPolicyData = value;
        return this;
    }

    public RI_QuoteSubmissionPayloadGenerator setBuildForQuoteSubmission(Boolean value){
        this.finalBuildForQuoteSubmission = value;
        return this;
    }

    public String build(){
        Map<String, Object> objectPayload = new Map<String, Object>();
        Boolean buildDefaultPayload = true;
        //Policy Data
        if(String.isNotBlank(this.quoteRequest.JSON_Payload__c)){
            //If we have an existing payload add on to it.
            objectPayload = (Map<String, Object>)JSON.deserializeUntyped(this.quoteRequest.JSON_Payload__c);
            if(objectPayload.containsKey(POLICY_DATA_KEY)){
                Map<String, Object> policyData = (Map<String, Object>)objectPayload.get(POLICY_DATA_KEY);
                if (!this.useExistingPolicyData) {
                    //Currently only for follow ups
                    Map<String, Object> quoteSubmissionData = buildQuoteSubmissionFromQuestions(null);
                    Map<String, Object> mergedData = deepMerge(policyData, quoteSubmissionData);
                    policyData.clear();
                    /**
                     * In case of Follow up, only the triggering question will be in the payload. @see {quoteFollowupQuestion.js #getFollowupQuestions()}
                     * This is not sufficient to build the final payload to get appropriate question from Phoenix Service.
                     * For example, question SAGE_EZLYNX_HOME_0027 is a follow up question for its controlling question SAGE_EZLYNX_HOME_0104.
                     * Since SAGE_EZLYNX_HOME_0027 is a choice type question which again has conditional choices based on another question SAGEPLHOME0012.
                     * Therefore if we only returned response from buildQuoteSubmissionFromQuestions(null) then we will not have correct choices for SAGE_EZLYNX_HOME_0027.
                     * So we send merged one that has both old and new context.
                     */
                    policyData.putAll(mergedData);
                } else {
                    policyData.putAll(buildQuoteSubmissionFromQuestions(policyData));
                }
                // This is building the final note when the quote is being submitted.
                if (this.finalBuildForQuoteSubmission) {
                    policyData.put(STATUS_TRANSACTION_KEY, RI_CalloutServicesUtil.buildStatusTransactionNode(quoteRequest));
                }
                buildDefaultPayload = false;
            }
        }
        //Build default Policy Data 
        if(buildDefaultPayload){
            objectPayload.put(POLICY_DATA_KEY, buildQuoteSubmissionFromQuestions(null));
        }
        //Carrier Data
        objectPayload.put(CARRIER_KEY, RI_CalloutServicesUtil.buildCarrierNode(quoteRequest));
        //Address Data
        if(!objectPayload.containsKey(ADDRESS_KEY)){
            objectPayload.put(ADDRESS_KEY, RI_CalloutServicesUtil.buildAddressNode(quoteRequest));
        }
        return JSON.serialize(objectPayload);
    }

    @TestVisible
    Map<String, Object> buildQuoteSubmissionFromQuestions(Map<String, Object> existingData){
        Map<String, Object> finalPayload = new Map<String, Object>();
        if(existingData != null && !existingData.isEmpty()){
            finalPayload = existingData;
        }
        Double dwellingLimit = 0;
        // Loop through to make sure we get the Dwelling Limit for HOME coverage limit calcuations first.
        for (RI_QuestionWrapper questionWrapper : questions) {
            if (
                questionWrapper.questionId == RI_QIDs.QUESTION_ID_DWELLING_LIMIT &&
                questionWrapper.answer != null
            ) {
                dwellingLimit = Double.valueOf(questionWrapper.answer);
                break;
            }
            if(questionWrapper.isMultiSelect && questionWrapper.acordPath.endsWithIgnoreCase('[0]')){
                //The UI returns a list of string for multi-selects
                //so we don't need to do any conversion, just treat them as a normal key:value pair
                questionWrapper.acordPath = questionWrapper.acordPath.substringBeforeLast('[0]');
            }
        }

        for(RI_QuestionWrapper currentQuestion : questions){
            Map<String, Object> currentQuestionMap = new Map<String, Object>();
            if(QUESTION_PATH_TO_NODE_NAME.get(currentQuestion.acordPath) != null && existingData != null && existingData.containsKey(QUESTION_PATH_TO_NODE_NAME.get(currentQuestion.acordPath))){
                List<Object> currentQuestionList = (List<Object> ) existingData.get(QUESTION_PATH_TO_NODE_NAME.get(currentQuestion.acordPath));
                if(currentQuestionList != null && !currentQuestionList.isEmpty()){
                    currentQuestionMap = (Map<String, Object> )currentQuestionList[0];
                }
            }
            if(canProcessQuestion(currentQuestion)){
                Object questionAnswer;
                if (RI_QuestionWrapperHelper.QUESTION_IDS_FOR_PERCENTAGE_OVERRIDE.contains(currentQuestion.questionId)) {
                    questionAnswer = Double.valueOf(currentQuestion.answer) * dwellingLimit / 100;
                } else if (currentQuestion.questionId == RI_QIDs.QUESTION_ID_DRIVER_TO_VEHICLE) {
                    // We need to insert the relationship of vehicleId, since we're never given the acordpath for it.
                    // This needs to be in addition the driverId answer in the payload.
                    Map<String, Object> driverVehicle = new Map<String, Object>{
                        'driverId' => currentQuestion.answer,
                        'vehicleId' => currentQuestion.relatedSubheaderCode
                    };
                    // Splitting the acordPath so we only use the driverVehicles[n] portion, and submit the
                    // driverVehicle map we've created with both the vehicleId and driverId as the questionAnswer.
                    List<String> splitAcordPath = currentQuestion.acordPath.split('\\.');
                    currentQuestion.acordPath = splitAcordPath[0];
                    questionAnswer = driverVehicle;
                } else {
                    questionAnswer = convertAnswerForType(currentQuestion.answer, currentQuestion.inputType);
                }
                finalPayload.putAll(traverseNodePath(currentQuestion.acordPath.split('\\.'), questionAnswer, finalPayload));
            }
            if(currentQuestion.hasFormQuestions){
                String currentNodeName = QUESTION_PATH_TO_NODE_NAME.get(currentQuestion.acordPath);
                Integer formEntryCounter = 1;
                List<Map<String, Object>> allEntries = new List<Map<String, Object>>();
                for(List<RI_QuestionWrapper> formEntry : currentQuestion.formEntries){
                    Map<String, Object> temp = new Map<String, Object>();
                    for(RI_QuestionWrapper subQuestion : formEntry){
                        // One step deeper for Forms within Forms (Violations/Accidents under Driver)
                        // TODO figure out a better way to make this more efficient.
                        if (subQuestion.hasFormQuestions) {
                            String subQuestionNodeName = QUESTION_PATH_TO_NODE_NAME.get(subQuestion.acordPath);
                            List<Map<String, Object>> allSubFormEntries = new List<Map<String,Object>>();
                            for (List<RI_QuestionWrapper> subFormEntries : subQuestion.formEntries) {
                                Map<String, Object> tempSubform = new Map<String,Object>();
                                for(RI_QuestionWrapper subFormEntry : subFormEntries) {
                                    if(subFormEntry.acordPath.contains(subQuestionnodeName)){
                                        //We need to remove extra acord path elements before we continue
                                        String splitPath = subFormEntry.acordPath.substringAfter(subQuestionNodeName);
                                        //Now that we have our new start path lets move forward
                                        List<String> pathToBeTrimmed = splitPath.split('\\.');
                                        if(pathToBeTrimmed.size() > 1){
                                            pathToBeTrimmed.remove(0);
                                            subFormEntry.acordPath = String.join(pathToBeTrimmed, '.');
                                        }
                                    }
                                    List<String> modAcordPath = subFormEntry.acordPath.split('\\.');
                                    if(modAcordPath.size() > 1){
                                        modAcordPath.remove(0);
                                    }
                                    Object subQA = convertAnswerForType(subFormEntry.answer, subFormEntry.inputType);
                                    tempSubform.putAll(traverseNodePath(modAcordPath, subQA, tempSubform));
                                }
                                allSubFormEntries.add(tempSubform);
                            }
                            temp.put(subQuestionNodeName, allSubFormEntries);
                        } else {
                            if(subQuestion.acordPath != null){
                                List<String> modAcordPath = subQuestion.acordPath.split('\\.');
                                if(modAcordPath.size() > 1){
                                    modAcordPath.remove(0);//trim the first path since we handled it
                                }
                                Object subQA = convertAnswerForType(subQuestion.answer, subQuestion.inputType);
                                temp.putAll(traverseNodePath(modAcordPath, subQA, temp));
                            }
                        }
                    }
                    if(NODE_NAMES_FOR_IDS.contains(currentNodeName)) {
                        temp.put('id', String.valueOf(formEntryCounter));
                        formEntryCounter++;
                    }
                    for(String existingKey : currentQuestionMap.keyset()){
                        if(!temp.keySet().contains(existingKey)){
                            temp.put(existingKey, currentQuestionMap.get(existingKey));
                        }
                    }
                    allEntries.add(temp);
                }
                //Rebuild the entry node every time
                finalPayload.put(currentNodeName, allEntries);
            }
        }
        return finalPayload;
    }

    @TestVisible
    Object convertAnswerForType(Object answer, String questionType){
        if (questionType.equalsIgnorecase('date') && (answer instanceof String)) {
            return RI_Utils.convertDateStringToEpochLong(( String ) answer);
        } else if (questionType.equalsIgnorecase('address')) {
            if (answer instanceof Map<Object, Object>){
                Map<Object, Object> answerConverted = ( Map<Object, Object> )answer;
                // Taking out 'County' so that EZLynx does not reject the county entered for rating.
                String county = (String)answerConverted.get('county');
                String cleanedCounty = county?.replace('County', '').trim();
                return new Map<String, Object>{
                    'line1' => answerConverted.get('street'),
                    'city' => answerConverted.get('city'),
                    'stateOrProvinceCode' => answerConverted.get('stateCode'),
                    'postalCode' => answerConverted.get('postalCode'),
                    'county' => cleanedCounty,
                    'typeCode' => MAILING_ADDRESS_TYPE_CODE
                };
            }
        } else if (questionType.equalsIgnorecase('year') && (answer instanceof String)){
            return Integer.valueOf(( String ) answer);
        }else if(questionType.equalsIgnorecase('phone')){
            return RI_PhoneUtility.stripFormatting(( String ) answer);
        }
        return answer;
    }

    Boolean canProcessQuestion(RI_QuestionWrapper question){
        return String.isNotBlank(question.acordPath) //need a path to write the data to
                && question.answer != null //need an answer for the question
                && !question.hasFormQuestions; // Special handling for the form questions as they can have multiple entries
    }

    /**
     * @description A wrapper class to hold the state for the recursive node path traversal.
     *              This helps to reduce the number of parameters passed between helper methods.
     */
    private class TraversalState {
        Map<String, Object> parent;
        List<String> nodePath;
        Object nodeValue;
        String currentNodeKey;
        Boolean isArrayElement;

        TraversalState(Map<String, Object> parent, List<String> nodePath, Object nodeValue) {
            this.parent = parent;
            this.nodePath = nodePath;
            this.nodeValue = nodeValue;
            
            String currentNodeName = nodePath[0];
            this.currentNodeKey = currentNodeName.substringBefore('[');
            this.isArrayElement = currentNodeName.contains('[');
        }
    }

    /**
     * @description Recursively builds a nested map structure from a path list (e.g., ['grandparent', 'parent', 'child']).
     *              This method serves as the entry point and orchestrator for the traversal logic.
     * @param nodePath A list of strings representing the path to the node.
     * @param nodeValue The value to set at the final node.
     * @param parentObject The initial object to build upon, can be a Map or List.
     * @return A map representing the fully constructed path.
     */
    static Map<String, Object> traverseNodePath(List<String> nodePath, Object nodeValue, Object parentObject) {
        Map<String, Object> parent;
        if (parentObject instanceof Map<String, Object>) {
            parent = (Map<String, Object>) parentObject;
        } else if (parentObject instanceof List<Object>) {
            List<Object> parentList = (List<Object>) parentObject;
            parent = parentList.isEmpty() ? new Map<String, Object>() : (Map<String, Object>) parentList[0];
        } else {
            parent = new Map<String, Object>();
        }

        TraversalState state = new TraversalState(parent, nodePath, nodeValue);
        
        if (state.nodePath.size() > 1) {
            handleRecursiveStep(state);
        } else {
            setFinalNodeValue(state);
        }
        
        return state.parent;
    }

    /**
     * @description Handles the recursive step of the node path traversal. It finds the next node,
     *              triggers the next recursive call, and updates the parent with the result.
     * @param state The current state of the traversal.
     */
    private static void handleRecursiveStep(TraversalState state) {
        Object nextNodeObject = state.parent.containsKey(state.currentNodeKey) ? state.parent.get(state.currentNodeKey) : new Map<String, Object>();
        
        List<String> nextNodePath = new List<String>(state.nodePath);
        nextNodePath.remove(0);
        
        Map<String, Object> resultingNode = traverseNodePath(nextNodePath, state.nodeValue, nextNodeObject);
        
        if (!resultingNode.isEmpty()) {
            updateParentNode(state, resultingNode);
        }
    }

    /**
     * @description Updates the parent map with the processed child node from a recursive call.
     * @param state The current state of the traversal.
     * @param childNode The resulting node from the recursive call.
     */
    private static void updateParentNode(TraversalState state, Map<String, Object> childNode) {
        if (state.isArrayElement) {
            state.parent.put(state.currentNodeKey, new List<Map<String, Object>>{ childNode });
        } else {
            state.parent.put(state.currentNodeKey, childNode);
        }
    }

    /**
     * @description Sets the final value on a node when the end of the path is reached (the base case for the recursion).
     * @param state The current state of the traversal.
     */
    private static void setFinalNodeValue(TraversalState state) {
        if (state.isArrayElement) {
            if (state.parent.containsKey(state.currentNodeKey) && state.parent.get(state.currentNodeKey) instanceof List<Object> && state.currentNodeKey != 'addresses') {
                ((List<Object>)state.parent.get(state.currentNodeKey)).add(state.nodeValue);
            } else {
                state.parent.put(state.currentNodeKey, new List<Object>{ state.nodeValue });
            }
        } else {
            state.parent.put(state.currentNodeKey, state.nodeValue);
        }
    }

    /**
     * @description Recursively merges two maps. If a key exists in both maps and its value is a map, 
     * it merges the nested maps. Otherwise, it overwrites the value in the original map 
     * with the value from the new map.
     * @param original The base map to merge into.
     * @param newMap The map with new data to merge from.
     * @return A new map containing the merged data.
     */
    public static Map<String, Object> deepMerge(Map<String, Object> original, Map<String, Object> newMap) {
        Map<String, Object> mergedMap = new Map<String, Object>();
        mergedMap.putAll(original);

        for (String key : newMap.keySet()) {
            Object newValue = newMap.get(key);
            if (mergedMap.containsKey(key)) {
                Object originalValue = mergedMap.get(key);
                if (originalValue instanceof Map<String, Object> && newValue instanceof Map<String, Object>) {
                    mergedMap.put(key, deepMerge((Map<String, Object>) originalValue, (Map<String, Object>) newValue));
                } else {
                    mergedMap.put(key, newValue);
                }
            } else {
                mergedMap.put(key, newValue);
            }
        }
        return mergedMap;
    }
}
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

    /**
     * @description Default constructor to initialize the payload generator.
     */
    public RI_QuoteSubmissionPayloadGenerator(){
        objectPayload = new Map<String, Object>();
    }

    /**
     * @description Sets the list of questions to be processed into the payload.
     * @param questionData A list of RI_QuestionWrapper objects.
     * @return The instance of the payload generator for chaining.
     */
    public RI_QuoteSubmissionPayloadGenerator setQuestions(List<RI_QuestionWrapper> questionData){
        if (questionData != null) {
            this.questions = questionData;
        } else {
            this.questions = new List<RI_QuestionWrapper>();
        }
        return this;
    }

    /**
     * @description Sets the quote request record to be used.
     * @param request The Quote_Request__c record.
     * @return The instance of the payload generator for chaining.
     */
    public RI_QuoteSubmissionPayloadGenerator setQuoteRequest(Quote_Request__c request){
        this.quoteRequest = request;
        return this;
    }

    /**
     * @description Sets a flag to determine whether to use existing policy data from the payload.
     * @param value Boolean flag.
     * @return The instance of the payload generator for chaining.
     */
    public RI_QuoteSubmissionPayloadGenerator setUseExistingPolicyData(Boolean value){
        this.useExistingPolicyData = value;
        return this;
    }

    /**
     * @description Sets a flag to indicate if this is the final build for submission, which adds transaction status.
     * @param value Boolean flag.
     * @return The instance of the payload generator for chaining.
     */
    public RI_QuoteSubmissionPayloadGenerator setBuildForQuoteSubmission(Boolean value){
        this.finalBuildForQuoteSubmission = value;
        return this;
    }

    /**
     * @description Main method to build the final JSON payload string. It deserializes an existing payload if present,
     *              processes questions to update the policy data, and adds carrier and address information.
     * @return A JSON-serialized string representing the final payload.
     */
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

    /**
     * @description Orchestrates the construction of the final payload map from a list of questions.
     *              It initializes the payload, processes simple and form-based questions, and returns the result.
     * @param existingData An optional map of existing data to build upon.
     * @return A map representing the complete quote submission payload derived from the questions.
     */
    @TestVisible
    Map<String, Object> buildQuoteSubmissionFromQuestions(Map<String, Object> existingData) {
        Map<String, Object> finalPayload = new Map<String, Object>();
        if (existingData != null && !existingData.isEmpty()) {
            finalPayload = existingData;
        }

        Double dwellingLimit = getDwellingLimit(questions);

        for (RI_QuestionWrapper currentQuestion : questions) {
            if (canProcessQuestion(currentQuestion)) {
                processSimpleQuestion(currentQuestion, finalPayload, dwellingLimit);
            }
            if (currentQuestion.hasFormQuestions) {
                processFormQuestion(currentQuestion, finalPayload, existingData);
            }
        }
        return finalPayload;
    }

    /**
     * @description Extracts the dwelling limit from the list of questions and handles multi-select path adjustments.
     * @param questions The list of question wrappers.
     * @return The dwelling limit value.
     */
    private Double getDwellingLimit(List<RI_QuestionWrapper> questions) {
        Double dwellingLimit = 0;
        for (RI_QuestionWrapper questionWrapper : questions) {
            if (questionWrapper.questionId == RI_QIDs.QUESTION_ID_DWELLING_LIMIT && questionWrapper.answer != null) {
                dwellingLimit = Double.valueOf(questionWrapper.answer);
                break;
            }
            if (questionWrapper.isMultiSelect && questionWrapper.acordPath.endsWithIgnoreCase('[0]')) {
                // The UI returns a list of string for multi-selects so we don't need to do any conversion
                questionWrapper.acordPath = questionWrapper.acordPath.substringBeforeLast('[0]');
            }
        }
        return dwellingLimit;
    }

    /**
     * @description Processes a single, non-form question and updates the payload.
     * @param question The question wrapper to process.
     * @param payload The main payload map to update.
     * @param dwellingLimit The dwelling limit for percentage-based calculations.
     */
    private void processSimpleQuestion(RI_QuestionWrapper question, Map<String, Object> payload, Double dwellingLimit) {
        Object questionAnswer = getQuestionAnswer(question, dwellingLimit);
        String[] pathParts = question.acordPath.split('\\.');
        payload.putAll(traverseNodePath(new List<String>(pathParts), questionAnswer, payload));
    }

    /**
     * @description Determines the correct value for a question's answer based on its type and special handling rules.
     * @param question The question wrapper.
     * @param dwellingLimit The dwelling limit for percentage-based calculations.
     * @return The processed answer object.
     */
    private Object getQuestionAnswer(RI_QuestionWrapper question, Double dwellingLimit) {
        if (RI_QuestionWrapperHelper.QUESTION_IDS_FOR_PERCENTAGE_OVERRIDE.contains(question.questionId)) {
            return Double.valueOf(question.answer) * dwellingLimit / 100;
        } else if (question.questionId == RI_QIDs.QUESTION_ID_DRIVER_TO_VEHICLE) {
            List<String> splitAcordPath = question.acordPath.split('\\.');
            question.acordPath = splitAcordPath[0];
            return new Map<String, Object>{
                'driverId' => question.answer,
                'vehicleId' => question.relatedSubheaderCode
            };
        }
        return convertAnswerForType(question.answer, question.inputType);
    }

    /**
     * @description Processes a question that contains a form with multiple entries.
     * @param question The form question wrapper.
     * @param payload The main payload map to update.
     * @param existingData The existing data map to reference.
     */
    private void processFormQuestion(RI_QuestionWrapper question, Map<String, Object> payload, Map<String, Object> existingData) {
        String currentNodeName = QUESTION_PATH_TO_NODE_NAME.get(question.acordPath);
        Map<String, Object> currentQuestionMap = new Map<String, Object>();

        if (existingData != null && existingData.containsKey(currentNodeName)) {
            List<Object> currentQuestionList = (List<Object>) existingData.get(currentNodeName);
            if (currentQuestionList != null && !currentQuestionList.isEmpty()) {
                currentQuestionMap = (Map<String, Object>) currentQuestionList[0];
            }
        }

        List<Map<String, Object>> allEntries = buildFormEntries(question, currentQuestionMap);
        payload.put(currentNodeName, allEntries);
    }

    /**
     * @description Builds the list of entries for a form question by processing each entry.
     * @param question The form question wrapper.
     * @param currentQuestionMap A map of the current question's existing data.
     * @return A list of maps, where each map is a single form entry.
     */
    private List<Map<String, Object>> buildFormEntries(RI_QuestionWrapper question, Map<String, Object> currentQuestionMap) {
        List<Map<String, Object>> allEntries = new List<Map<String, Object>>();
        Integer formEntryCounter = 1;
        String currentNodeName = QUESTION_PATH_TO_NODE_NAME.get(question.acordPath);

        for (List<RI_QuestionWrapper> formEntry : question.formEntries) {
            Map<String, Object> temp = processSubQuestions(formEntry);

            if (NODE_NAMES_FOR_IDS.contains(currentNodeName)) {
                temp.put('id', String.valueOf(formEntryCounter++));
            }

            for (String existingKey : currentQuestionMap.keySet()) {
                if (!temp.containsKey(existingKey)) {
                    temp.put(existingKey, currentQuestionMap.get(existingKey));
                }
            }
            allEntries.add(temp);
        }
        return allEntries;
    }

    /**
     * @description Processes the sub-questions within a single form entry.
     * @param formEntry A list of sub-question wrappers for one entry.
     * @return A map representing the payload for a single form entry.
     */
    private Map<String, Object> processSubQuestions(List<RI_QuestionWrapper> formEntry) {
        Map<String, Object> temp = new Map<String, Object>();
        for (RI_QuestionWrapper subQuestion : formEntry) {
            if (subQuestion.hasFormQuestions) {
                processNestedForm(subQuestion, temp);
            } else if (subQuestion.acordPath != null) {
                List<String> modAcordPath = new List<String>(subQuestion.acordPath.split('\\.'));
                if (modAcordPath.size() > 1) {
                    modAcordPath.remove(0);
                }
                Object subQA = convertAnswerForType(subQuestion.answer, subQuestion.inputType);
                temp.putAll(traverseNodePath(modAcordPath, subQA, temp));
            }
        }
        return temp;
    }

    /**
     * @description Processes a nested form within a form entry.
     * @param subQuestion The nested form question wrapper.
     * @param temp The payload map for the current form entry to update.
     */
    private void processNestedForm(RI_QuestionWrapper subQuestion, Map<String, Object> temp) {
        String subQuestionNodeName = QUESTION_PATH_TO_NODE_NAME.get(subQuestion.acordPath);
        List<Map<String, Object>> allSubFormEntries = new List<Map<String, Object>>();
        for (List<RI_QuestionWrapper> subFormEntries : subQuestion.formEntries) {
            Map<String, Object> tempSubform = new Map<String, Object>();
            for (RI_QuestionWrapper subFormEntry : subFormEntries) {
                if (subFormEntry.acordPath.contains(subQuestionNodeName)) {
                    String splitPath = subFormEntry.acordPath.substringAfter(subQuestionNodeName);
                    List<String> pathToBeTrimmed = new List<String>(splitPath.split('\\.'));
                    if (pathToBeTrimmed.size() > 1) {
                        pathToBeTrimmed.remove(0);
                        subFormEntry.acordPath = String.join(pathToBeTrimmed, '.');
                    }
                }
                List<String> modAcordPath = new List<String>(subFormEntry.acordPath.split('\\.'));
                if (modAcordPath.size() > 1) {
                    modAcordPath.remove(0);
                }
                Object subQA = convertAnswerForType(subFormEntry.answer, subFormEntry.inputType);
                tempSubform.putAll(traverseNodePath(modAcordPath, subQA, tempSubform));
            }
            allSubFormEntries.add(tempSubform);
        }
        temp.put(subQuestionNodeName, allSubFormEntries);
    }

    /**
     * @description Converts a raw answer object to the appropriate data type or format based on the question's input type.
     * @param answer The raw answer value from the question.
     * @param questionType The input type of the question (e.g., 'date', 'address', 'year').
     * @return The converted answer object, or the original object if no specific conversion is needed.
     */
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

    /**
     * @description Determines if a question can be processed based on its properties.
     * @param question The RI_QuestionWrapper to check.
     * @return True if the question has a path, an answer, and is not a form question; false otherwise.
     */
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
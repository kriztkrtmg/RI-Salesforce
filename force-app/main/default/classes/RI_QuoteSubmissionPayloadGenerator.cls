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
     * Recursive function to build the nodes based on acord path.
     */
    static Map<String, Object> traverseNodePath(List<String> nodePath, Object nodeValue, Object parentObject){
        Map<String, Object> parent;
        //Have to run these seperate, key is final node name
        String currentNodeName = nodePath[0];
        String currentNodeKey = nodePath[0].substringBefore('[');
        Integer acordIndex = nodePath[0].contains(']') ? Integer.valueOf(nodePath[0].substringBetween('[', ']')) : null;
        //We have to be able to handle the parent as a map<String, Object> so get to that map
        if (parentObject instanceof List<Map<String, Object>>){
            List<Map<String, Object>> conversionObject = ( List<Map<String,Object>> ) parentObject;
            parent = conversionObject[0];
        } else if (parentObject instanceof List<Object>) {
            List<Object> conversionListObject = ( List<Object> ) parentObject;
            parent = (Map<String, Object>) conversionListObject[0];
        } else if (parentObject instanceof Map<String, Object>) {
            parent = ( Map<String, Object> ) parentObject;
        }

        if(nodePath.size()-1 > 0){
            //No matter what we are going one level deeper, so trim the list now.
            nodePath.remove(0);
            Map<String, Object> currentNode;
            if(parent.containsKey(currentNodeKey)){
                Object nextNode;
                Boolean useDefaultNextNode = true;
                //Check if the child is a LIST and if it is grab the correct element for the acordPath
                //Need more testing to determine if this is needed, since the child checks the parent later on as well.
                if (parent.get(currentNodeKey) instanceof List<Map<String, Object>> && acordIndex != null){
                    List<Map<String, Object>> conversionObject = ( List<Map<String,Object>> ) parent.get(currentNodeKey);
                    if (conversionObject.size()-1 >= acordIndex) {
                        nextNode = conversionObject[acordIndex];
                        useDefaultNextNode = false;
                    }
                } else if (parent.get(currentNodeKey) instanceof List<Object> && acordIndex != null) {
                    List<Object> conversionListObject = ( List<Object> ) parent.get(currentNodeKey);
                    if (conversionListObject.size()-1 >= acordIndex) {
                        nextNode = (Map<String, Object>) conversionListObject[acordIndex];
                        useDefaultNextNode = false;
                    }
                }
                //Use boolean instead of a bunch of else statements
                if(useDefaultNextNode){
                    nextNode = parent.get(currentNodeKey);
                }
                //Go a node deeper into the existing stack
                currentNode = traverseNodePath(nodePath, nodeValue, nextNode);
            }else{
                //Go a node deeper with a fresh parent object
                currentNode = traverseNodePath(nodePath, nodeValue, new Map<String, Object>());
            }
            if(!currentNode.isEmpty()){
                if(currentNodeName == currentNodeKey){
                    //push the currentNode node as a map
                    parent.put(currentNodeKey, currentNode);
                }else{
                    //The current node is now an element that goes into the parent list
                    //We must check if the parent held elements.
                    //If the parent had elements, check if we have an index to replace that node
                    //Else create a new list
                    //THIS MAKES US ACORD PATH STRICT. TWO QUESTIONS WITH `insured.emails[0].email` WILL OVERWRITE EACHOTHER.
                    Boolean createNewList = true;
                    if (parent.get(currentNodeKey) instanceof List<Map<String, Object>> && acordIndex != null){
                        List<Map<String, Object>> conversionObject = ( List<Map<String,Object>> ) parent.get(currentNodeKey);
                        if(conversionObject.size() - 1 >= acordIndex){
                            conversionObject[acordIndex] = currentNode;
                            createNewList = false;
                        }
                    } else if (parent.get(currentNodeKey) instanceof List<Object> && acordIndex != null) {
                        List<Object> conversionObject = ( List<Object> ) parent.get(currentNodeKey);
                        if(conversionObject.size() - 1 >= acordIndex){
                            conversionObject[acordIndex] = currentNode;
                            createNewList = false;
                        }
                    }
                    //Use this boolean instead of a bunch of ELSE statements
                    if(createNewList){
                        parent.put(currentNodeKey, new List<Map<String, Object>>{currentNode});
                    }
                }
            }
        }else{
            if(currentNodeName != currentNodeKey){
                //The last node is an array, and we need to check if it already exists so we can add to the array
                //Addresses[0] nodes should only ever have one element inside of them.
                if (parent.containsKey(currentNodeKey) && currentNodeKey != 'addresses') {
                    List<Object> nodeValues = (List<Object>) parent.get(currentNodeKey);
                    nodeValues.add(nodeValue);
                    parent.put(currentNodeKey, nodeValues);
                } else {
                    parent.put(currentNodeKey, new List<Object>{ nodeValue });
                }
            }else{
                //The last node is a map
                parent.put(currentNodeKey, nodeValue);
            }
        }
        return parent;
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
@SuppressWarnings(
    'PMD.NcssMethodCount, PMD.AvoidDeeplyNestedIfStmts, PMD.EmptyStatementBlock, PMD.CognitiveComplexity, PMD.ExcessivePublicCount, PMD.ExcessiveParameterList'
)
public without sharing class RI_QuotingHelper {
    static final String POLICY_DATA_KEY = 'policyData';
    public static final String CARRIER = 'Carrier';
    static final String ERROR_MESSAGE = 'An error has occured. Please contact the Renegade SalesforceTeam. Please include this Log#: ';
    static final List<String> BASE_ADDRESS_FIELDS = new List<String>{
        'Street',
        'City',
        'StateCode',
        'PostalCode',
        'CountryCode'
    };
    static final List<String> PROPERTY_ADDRESS_FIELDS = new List<String>{
        'Property_Street__c',
        'Property_City__c',
        'Property_State__c',
        'Property_Country__c',
        'Property_Postal_Code__c',
        'Property_County__c'
    };

    public static Quote__c createQuote(
        Quote_Request__c quoteRequest,
        RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse quoteResultResponse
    ) {
        Quote__c carrierQuote = new Quote__c();
        carrierQuote.Quote_Request__c = quoteRequest.Id;
        carrierQuote.Policy__c = quoteRequest.Policy__c;

        //commenting out see discription #VRNA-180
        //carrierQuote.ContactId = quoteRequest.Policy__r.Primary_Contact__r.Id;

        carrierQuote.Name = quoteRequest.Policy__r.Name + quoteResultResponse.carrierName;
        carrierQuote.Quoting_with__c = CARRIER;
        carrierQuote.Transaction_Id__c = quoteResultResponse.transactionId;
        if (quoteResultResponse.bridgeURL.length() <= 255) {
            carrierQuote.Bridge_URL__c = quoteResultResponse.bridgeURL;
        } else {
            carrierQuote.Full_Bridge_URL__c = quoteResultResponse.bridgeURL;
        }
        carrierQuote.Expected_Premium__c = quoteResultResponse.amountPremiumTotal;
        carrierQuote.Policy_Term__c = quoteResultResponse.policyTerm;
        carrierQuote.Carrier_Response__c = JSON.serializePretty(quoteResultResponse);

        return carrierQuote;
    }

    public static Proposed_Carrier__c createProposedCarrier(
        Quote_Request__c quoteRequest,
        RI_QuoteSubmissionCalloutService.QuoteResultFlattenedResponse quoteResultResponse,
        Map<String, Id> quotingCarrierCodeToCarrierAccountMap
    ) {
        Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c();
        proposedCarrier.Quote_Request__c = quoteRequest.Id;
        proposedCarrier.Policy__c = quoteRequest.Policy__c;
        proposedCarrier.Policy_Term__c = quoteResultResponse.policyTerm;
        proposedCarrier.Premium__c = quoteResultResponse.amountPremiumTotal;
        proposedCarrier.Source__c = 'Quoting Tool';
        proposedCarrier.Status__c = 'Received from Carrier';
        proposedCarrier.Quoting_Carrier_Code__c = quoteResultResponse.carrierCode;
        if (quotingCarrierCodeToCarrierAccountMap.containsKey(quoteResultResponse.carrierCode)) {
            proposedCarrier.Carrier_Name__c = quotingCarrierCodeToCarrierAccountMap.get(
                quoteResultResponse.carrierCode
            );
            return proposedCarrier;
        }
        return new Proposed_Carrier__c();
    }

    /**
     * Called when we want to pre-populate data into the question wrappers
     * Left as seperate function incase we want to show the end user what is going on during loading
     */

    public static List<RI_QuestionWrapper> prepopulateQuestionWrappers(
        Quote_Request__c quoteRequest,
        String category,
        List<RI_QuestionWrapper> questions,
        String selectedAssetId,
        List<RI_QuestionWrapper> selectedFormQuestions
    ) {
        if (questions == null || questions.isEmpty()) {
            return new List<RI_QuestionWrapper>();
        }
        Map<String, Object> questionIdToValue = new Map<String, Object>();
        Map<String, Set<String>> objectToFieldList = new Map<String, Set<String>>();
        Map<String, Object> policyData = new Map<String, Object>();
        if (String.isNotBlank(quoteRequest.JSON_Payload__c)) {
            Map<String, Object> fullPayload = (Map<String, Object>) JSON.deserializeUntyped(
                quoteRequest.JSON_Payload__c
            );
            if (fullPayload.containsKey(POLICY_DATA_KEY)) {
                policyData = (Map<String, Object>) fullPayload.get(POLICY_DATA_KEY);
            }
        }
        setAnswerToObjectMap(
            quoteRequest,
            policyData,
            objectToFieldList,
            questionIdToValue,
            questions,
            selectedAssetId,
            selectedFormQuestions
        );
        try {
            Map<String, SObject> objectTypeToObject = new Map<String, SObject>();
            for (String objectType : objectToFieldList.keySet()) {
                //This is a huge no no in SF development but it is the fastest way I could find to dynamically get objects/fields
                String fullQuery = buildQuery(objectType, objectToFieldList.get(objectType), quoteRequest);
                if (String.isNotBlank(fullQuery)) {
                    objectTypeToObject.put(objectType, Database.query(fullQuery));
                }
            }
            List<RI_QuestionWrapper> followupQuestions = new List<RI_QuestionWrapper>();
            for (RI_QuestionWrapper currentQuestion : questions) {
                setAnswerToQuestion(currentQuestion, questionIdToValue, objectTypeToObject);
                if (
                    currentQuestion.hasFollowUp != null &&
                    currentQuestion.hasFollowUp &&
                    currentQuestion.answer != null
                ) {
                    followupQuestions.add(currentQuestion);
                }
            }
            if (!followupQuestions.isEmpty()) {
                List<RI_QuestionWrapper> availableFollowupQuestions = RI_QuotingQuestionHelper.getFollowUpQuestion(
                    quoteRequest.Id,
                    category,
                    followupQuestions,
                    selectedAssetId,
                    false,
                    selectedFormQuestions
                );
                questions.addAll(
                    prepopulateQuestionWrappers(
                        quoteRequest,
                        category,
                        availableFollowupQuestions,
                        selectedAssetId,
                        selectedFormQuestions
                    )
                );
            }

            if (
                !quoteRequest.Is_Cloned__c &&
                !quoteRequest.Is_coverage_prefilled__c &&
                (category == RI_QuestionCategoryType.SAGE_COVERAGE.name() ||
                category == RI_QuestionCategoryType.SAGE_COVERAGE_HOME.name())
            ) {
                Logger.debug('PREFILL COVERAGE VALUES: started to preFillCoverageValues');
                preFillCoverageValues(quoteRequest, questions);
                Logger.debug('PREFILL COVERAGE VALUES: finished to preFillCoverageValues');
                Logger.saveLog();
            }
        } catch (Exception dmle) {
            Logger.error(dmle.getMessage(), dmle);
            Logger.saveLog();
            throw new AuraHandledException(ERROR_MESSAGE + Logger.getTransactionId());
        }
        return questions;
    }

    /**
     * @description Updates the Is_coverage_prefilled__c field to true for a quote request.
     * @param quoteRequest The Quote_Request__c record to update
     */
    public static void setCoveragePrefilledToTrue(Quote_Request__c quoteRequest) {
        if (
            Schema.sObjectType.Quote_Request__c.isUpdateable() &&
            Schema.sObjectType.Quote_Request__c.fields.Is_coverage_prefilled__c.isUpdateable()
        ) {
            update new Quote_Request__c(Id = quoteRequest.Id, Is_coverage_prefilled__c = true);
        } else {
            Logger.error('PREFILL COVERAGE VALUES: Cannot update Quote_Request__c.Is_coverage_prefilled__c');
            Logger.saveLog();
        }
    }

    /**
     * @description Pre-fills coverage values for a quote request based on the associated policy's coverage data.
     * This method retrieves coverage values from Salesforce objects, maps them to quoting tool questions,
     * and updates the quote request with the mapped values.
     *
     * The process involves:
     * 1. Extracting coverage values from Salesforce objects
     * 2. Mapping these values to quoting tool questions using predefined rules
     * 3. Processing and transforming the values as needed
     * 4. Updating the quote request with the pre-filled values
     *
     * @param quoteRequest The Quote_Request__c record to be pre-filled with coverage values
     * @param questions List of RI_QuestionWrapper objects representing the quoting tool questions
     * @see RI_Coverage_Extractor#getCoverageValues
     * @see RI_SobjectToQuotingToolCoverageRule#getFullCoverageFieldsToQuotingToolMappingRule
     */
    public static void preFillCoverageValues(Quote_Request__c quoteRequest, List<RI_QuestionWrapper> questions) {
        if (questions == null || questions.isEmpty()) {
            return;
        }

        Map<String, String> coverageValues = RI_Coverage_Extractor.getCoverageValues(quoteRequest.Policy__c);
        if (coverageValues == null || coverageValues.isEmpty()) {
            Logger.warn('PREFILL COVERAGE VALUES: No coverage value to prefill');
            Logger.saveLog();
            return;
        }

        Map<String, String> coverageMappingRule = RI_SobjectToQuotingToolCoverageRule.getFullCoverageFieldsToQuotingToolMappingRule();
        Map<String, RI_QuestionWrapper> questionMap = createQuestionMap(questions);

        Boolean isCoveragePrefilled = processCoverageValues(coverageValues, coverageMappingRule, questionMap);

        if (isCoveragePrefilled) {
            Logger.debug('PREFILL COVERAGE VALUES: isCoveragePrefilled: true');
            setCoveragePrefilledToTrue(quoteRequest);
            Logger.saveLog();
        }
    }

    /**
     * @description Creates a map of question wrappers for efficient lookup during coverage value processing.
     * @param questions List of RI_QuestionWrapper objects to be mapped
     * @return Map<String, RI_QuestionWrapper> Map where keys are question IDs and values are question wrappers
     */
    private static Map<String, RI_QuestionWrapper> createQuestionMap(List<RI_QuestionWrapper> questions) {
        Map<String, RI_QuestionWrapper> questionMap = new Map<String, RI_QuestionWrapper>();
        for (RI_QuestionWrapper q : questions) {
            questionMap.put(q.questionId, q);
        }
        return questionMap;
    }

    /**
     * @description Processes coverage values and maps them to quoting tool questions.
     * Transforms Salesforce values to quoting tool compatible values using RI_CoverageMapperUtility.
     *
     * @param coverageValues Map of coverage field names to their values from Salesforce
     * @param coverageMappingRule Map of Salesforce fields to quoting tool question IDs
     * @param questionMap Map of question wrappers for lookup
     * @return Boolean True if at least one coverage value was successfully pre-filled
     * @see RI_CoverageMapperUtility#transformSalesforceToQuotingToolValue
     */
    private static Boolean processCoverageValues(
        Map<String, String> coverageValues,
        Map<String, String> coverageMappingRule,
        Map<String, RI_QuestionWrapper> questionMap
    ) {
        Set<String> alreadyProcessedFields = new Set<String>();
        Boolean isCoveragePrefilled = false;

        // Get all dependent question IDs
        Set<String> dependentQuestionIds = new Set<String>(RI_CoverageMapperUtility.getAllDependentQuestionIds());

        /**
         * First process dependent questions
         * so that we can use the dependent question values to process other questions in next loop
         * for example, question dwelling limit is a dependent question for other structure limit question
         * single loop will not make sure that we have processed the dependent question before processing other questions
         */
        for (String salesforceField : coverageValues.keySet()) {
            if (alreadyProcessedFields.contains(salesforceField)) {
                continue;
            }

            String sanitizedField = RI_SobjectToQuotingToolCoverageRule.sanitizeKey(salesforceField);
            if (!coverageMappingRule.containsKey(sanitizedField)) {
                continue;
            }

            String quotingToolQuestionId = coverageMappingRule.get(sanitizedField);
            if (!dependentQuestionIds.contains(quotingToolQuestionId)) {
                continue;
            }

            isCoveragePrefilled |= processField(
                salesforceField,
                sanitizedField,
                coverageValues,
                coverageMappingRule,
                questionMap,
                alreadyProcessedFields
            );
        }

        // Then process remaining questions
        for (String salesforceField : coverageValues.keySet()) {
            if (alreadyProcessedFields.contains(salesforceField)) {
                continue;
            }

            String sanitizedField = RI_SobjectToQuotingToolCoverageRule.sanitizeKey(salesforceField);
            if (!coverageMappingRule.containsKey(sanitizedField)) {
                continue;
            }

            String quotingToolQuestionId = coverageMappingRule.get(sanitizedField);
            if (dependentQuestionIds.contains(quotingToolQuestionId)) {
                continue;
            }

            isCoveragePrefilled |= processField(
                salesforceField,
                sanitizedField,
                coverageValues,
                coverageMappingRule,
                questionMap,
                alreadyProcessedFields
            );
        }

        return isCoveragePrefilled;
    }

    /**
     * @description Processes a field mapping between Salesforce and the Quoting Tool.
     * This method handles the transformation of Salesforce field values to Quoting Tool question values
     * based on mapping rules and coverage values.
     *
     * @param salesforceField The original Salesforce field name
     * @param sanitizedField The sanitized field name used for mapping
     * @param coverageValues Map containing the coverage values from Salesforce
     * @param coverageMappingRule Map containing the mapping rules between Salesforce and Quoting Tool
     * @param questionMap Map containing the Quoting Tool questions and their details
     * @param alreadyProcessedFields Set to track which fields have been processed
     * @return Boolean Returns true if the field was successfully processed, false otherwise
     */
    private static Boolean processField(
        String salesforceField,
        String sanitizedField,
        Map<String, String> coverageValues,
        Map<String, String> coverageMappingRule,
        Map<String, RI_QuestionWrapper> questionMap,
        Set<String> alreadyProcessedFields
    ) {
        String quotingToolQuestionId = coverageMappingRule.get(sanitizedField);
        RI_QuestionWrapper questionDetailToPrefill = questionMap.get(quotingToolQuestionId);

        if (questionDetailToPrefill == null) {
            return false;
        }

        String prefillValue = getPrefillValue(salesforceField, sanitizedField, coverageValues, alreadyProcessedFields);
        String transformedValue = RI_CoverageMapperUtility.transformSalesforceToQuotingToolValue(
            prefillValue,
            quotingToolQuestionId,
            questionMap
        );

        questionDetailToPrefill.answer = transformedValue;
        return true;
    }

    /**
     * @description Retrieves the prefill value for a given field from coverage values.
     * Handles both simple and complex field mappings.
     *
     * @param salesforceField The original Salesforce field name
     * @param sanitizedField The sanitized field name used for mapping
     * @param coverageValues Map containing the coverage values from Salesforce
     * @param alreadyProcessedFields Set to track which fields have been processed
     * @return String The prefill value for the field
     */
    private static String getPrefillValue(
        String salesforceField,
        String sanitizedField,
        Map<String, String> coverageValues,
        Set<String> alreadyProcessedFields
    ) {
        if (!sanitizedField.contains(',')) {
            alreadyProcessedFields.add(salesforceField);
            return coverageValues.get(salesforceField);
        }

        return getComplexPrefillValue(sanitizedField, coverageValues, alreadyProcessedFields);
    }

    /**
     * @description Processes complex field mappings that involve multiple Salesforce fields
     * combined into a single Quoting Tool value.
     *
     * @param sanitizedField The sanitized field name containing comma-separated field names
     * @param coverageValues Map containing the coverage values from Salesforce
     * @param alreadyProcessedFields Set to track which fields have been processed
     * @return String The combined prefill value from multiple fields
     */
    private static String getComplexPrefillValue(
        String sanitizedField,
        Map<String, String> coverageValues,
        Set<String> alreadyProcessedFields
    ) {
        String[] complexKeyFields = sanitizedField.split(',');
        String prefillValue = '';

        for (String singleKey : complexKeyFields) {
            prefillValue += coverageValues.get(singleKey) + ',';
            alreadyProcessedFields.add(singleKey);
        }

        return prefillValue.substringBeforeLast(',');
    }

    private static void setAnswerToObjectMap(
        Quote_Request__c quoteRequest,
        Map<String, Object> policyData,
        Map<String, Set<String>> objectToFieldList,
        Map<String, Object> questionIdToValue,
        List<RI_QuestionWrapper> questions,
        String selectedAssetId,
        List<RI_QuestionWrapper> selectedFormQuestions
    ) {
        SObject asset = RI_QuotingQuestionHelper.getAssetByAssetId(quoteRequest, selectedAssetId);
        if (asset != null) {
            RI_QuotingQuestionHelper.fillupAnswerToQuestions(asset, questions);
        }
        for (RI_QuestionWrapper currentQuestion : questions) {
            if (selectedFormQuestions != null && !selectedFormQuestions.isEmpty()) {
                Object answer = getAnswerFromSelectedQuestions(currentQuestion, selectedFormQuestions);
                if (answer != null) {
                    questionIdToValue.put(currentQuestion.questionId, answer);
                }
            }
            if (policyData != null && !policyData.isEmpty()) {
                Object payloadValue = RI_QuoteSubmissionPayloadHelper.getValueFromPayload(
                    policyData,
                    currentQuestion.acordPath
                );
                if (payloadValue != null) {
                    if (
                        RI_QuestionWrapperHelper.QUESTION_IDS_FOR_PERCENTAGE_OVERRIDE.contains(
                            currentQuestion.questionId
                        )
                    ) {
                        Double dwellingLimit = Double.valueOf(
                            RI_QuoteSubmissionPayloadHelper.getValueFromPayload(policyData, 'dwell.coverages.DWELL')
                        );
                        if (payloadValue != null && dwellingLimit != null) {
                            payloadValue = Double.valueOf(payloadValue) / dwellingLimit * 100;
                        }
                    }
                    questionIdToValue.put(
                        currentQuestion.questionId,
                        convertValueByType(currentQuestion.inputType, payloadValue)
                    );
                    //Move to next question, we have what we need.
                    continue;
                }
            }
            //Grab primary source details
            if (
                String.isNotBlank(currentQuestion.sourceObjectType) &&
                String.isNotBlank(currentQuestion.sfObjectFieldSource)
            ) {
                String sfField = getSourceField(
                    currentQuestion.sfObjectFieldSource,
                    currentQuestion.sourceObjectType,
                    currentQuestion.addressPrefix
                );
                String objectType = currentQuestion.sourceObjectType;
                //If we have a field and object add them to the map
                //We ultimately have to do something twice and I like this if structure more
                if (objectToFieldList.containsKey(objectType)) {
                    objectToFieldList.get(objectType).add(sfField);
                } else {
                    objectToFieldList.put(objectType, new Set<String>{ sfField });
                }
            }
            //Grab secondary source details
            if (
                String.isNotBlank(currentQuestion.secondaryObjectType) &&
                String.isNotBlank(currentQuestion.secondaryFieldSource)
            ) {
                String sfField = getSourceField(
                    currentQuestion.secondaryFieldSource,
                    currentQuestion.secondaryObjectType,
                    currentQuestion.secondaryAddressPrefix
                );
                String objectType = currentQuestion.secondaryObjectType;
                //If we have a field and object add them to the map
                //We ultimately have to do something twice and I like this if structure more
                if (objectToFieldList.containsKey(objectType)) {
                    objectToFieldList.get(objectType).add(sfField);
                } else {
                    objectToFieldList.put(objectType, new Set<String>{ sfField });
                }
            }
        }
    }

    /**
     * @description Retrieves accident and violation data for a specific driver from the policy data.
     * @param quoteRequest The Quote_Request__c record containing the policy data
     * @param assetName The name of the driver to get violations for
     * @return List<Map<String,Object>> List of accident and violation records
     */
    public static List<Map<String, Object>> getAccidentViolationFromPolicy(
        Quote_Request__c quoteRequest,
        String assetName
    ) {
        if (String.isNotBlank(quoteRequest.JSON_Payload__c)) {
            Map<String, Object> fullPayload = (Map<String, Object>) JSON.deserializeUntyped(
                quoteRequest.JSON_Payload__c
            );
            if (fullPayload.containsKey(POLICY_DATA_KEY)) {
                Map<String, Object> policyData = (Map<String, Object>) fullPayload.get(POLICY_DATA_KEY);
                List<Object> drivers = (List<Object>) RI_QuoteSubmissionPayloadHelper.getValueFromPayload(
                    policyData,
                    'drivers'
                );
                if (drivers != null && !drivers.isEmpty()) {
                    Map<String, Object> selectedDriver = new Map<String, Object>();
                    for (Object rawDriver : drivers) {
                        Map<String, Object> driver = (Map<String, Object>) rawDriver;
                        String name = driver.get('surname') + ', ' + driver.get('givenName');
                        if (assetName == name) {
                            selectedDriver = driver;
                            break;
                        }
                    }
                    List<Object> accidentViolations = (List<Object>) RI_QuoteSubmissionPayloadHelper.getValueFromPayload(
                        selectedDriver,
                        'accidentViolations'
                    );
                    if (accidentViolations != null && !accidentViolations.isEmpty()) {
                        List<Map<String, Object>> violations = new List<Map<String, Object>>();
                        for (Object accident : accidentViolations) {
                            Map<String, Object> accidentViolation = (Map<String, Object>) accident;
                            violations.add(accidentViolation);
                        }
                        return violations;
                    }
                }
            }
        }
        return new List<Map<String, Object>>();
    }

    private static Object getAnswerFromSelectedQuestions(
        RI_QuestionWrapper currentQuestion,
        List<RI_QuestionWrapper> selectedFormQuestions
    ) {
        for (RI_QuestionWrapper question : selectedFormQuestions) {
            if (question.questionId == currentQuestion.questionId) {
                return question.answer;
            }
        }
        return null;
    }

    private static void setAnswerToQuestion(
        RI_QuestionWrapper currentQuestion,
        Map<String, Object> questionIdToValue,
        Map<String, SObject> objectTypeToObject
    ) {
        if (currentQuestion.answer != null) {
            //Return if the question already has its answer.
            return;
        }
        Object value = questionIdToValue.containsKey(currentQuestion.questionId)
            ? questionIdToValue.get(currentQuestion.questionId)
            : null;
        String currentInputType = currentQuestion.inputType;
        //If we dont have a value yet get primary
        if (value == null) {
            //Check source fields
            if (
                String.isNotBlank(currentQuestion.sfObjectFieldSource) &&
                String.isNotBlank(currentQuestion.sourceObjectType)
            ) {
                String sourceObject = currentQuestion.sourceObjectType; //for readability
                //make sure we have an object to work with
                if (objectTypeToObject.containsKey(sourceObject) && objectTypeToObject.get(sourceObject) != null) {
                    SObject data = objectTypeToObject.get(sourceObject);
                    if (currentInputType == 'address') {
                        value = RI_AddressHelpers.pullAddressFromObjectWithPrefix(data, currentQuestion.addressPrefix);
                    } else if (data.get(currentQuestion.sfObjectFieldSource) != null) {
                        value = convertValueByType(currentInputType, data.get(currentQuestion.sfObjectFieldSource));
                    }
                }
            }
        }
        //If we dont have a value yet get secondary
        if (value == null) {
            //check secondary source fields
            if (
                String.isNotBlank(currentQuestion.secondaryFieldSource) &&
                String.isNotBlank(currentQuestion.secondaryObjectType)
            ) {
                String sourceObject = currentQuestion.secondaryObjectType; //for readability
                //make sure we have an object to work with
                if (objectTypeToObject.containsKey(sourceObject) && objectTypeToObject.get(sourceObject) != null) {
                    SObject data = objectTypeToObject.get(sourceObject);
                    if (currentInputType == 'address') {
                        value = RI_AddressHelpers.pullAddressFromObjectWithPrefix(
                            data,
                            currentQuestion.secondaryAddressPrefix
                        );
                    } else if (data.get(currentQuestion.secondaryFieldSource) != null) {
                        value = convertValueByType(currentInputType, data.get(currentQuestion.secondaryFieldSource));
                    }
                }
            }
        }
        //final check if we have data for this qeustion
        if (value != null) {
            currentQuestion.answer = value;
        }
    }

    public static List<Map<String, Object>> getListFromPayload(Map<String, Object> policyData, String acordPath) {
        List<Object> values = (List<Object>) RI_QuoteSubmissionPayloadHelper.getValueFromPayload(policyData, acordPath);
        List<Map<String, Object>> convertedValues = new List<Map<String, Object>>();
        if (values != null && !values.isEmpty()) {
            for (Object v : values) {
                Map<String, Object> converted = (Map<String, Object>) v;
                convertedValues.add(converted);
            }
        }
        return convertedValues;
    }

    /**
     * Private helpers
     */
    static String getSourceField(String sfField, String sourceObject, String addressPrefix) {
        if (sfField.equalsIgnorecase('Address')) {
            if (sourceObject.equalsIgnorecase('Property__c')) {
                //Property has its own field set
                sfField = String.join(PROPERTY_ADDRESS_FIELDS, ',');
            } else {
                //Reset sfField so we can concat all address fields
                sfField = 'Mailing_County__c,';
                //concat all address fields with prefix
                for (String addressField : BASE_ADDRESS_FIELDS) {
                    sfField += addressPrefix + addressField + ',';
                }
                sfField = sfField.substringbeforeLast(',');
            }
        }
        return sfField;
    }

    static String buildQuery(String objectType, Set<String> fields, Quote_Request__c quoteRequest) {
        String objId = getObjectIdForType(objectType, quoteRequest);
        if (String.isBlank(objId)) {
            //we cannot query without an Id
            return null;
        }
        String qry = 'SELECT ' + String.join(new List<String>(fields), ',');
        qry += ' FROM ' + objectType;
        qry += ' WHERE Id = \'' + objId + '\'';
        return qry;
    }

    /**
     * @description Converts a value to the appropriate type based on the input type.
     * Handles various data types including address, date, time, integer, phone, and boolean.
     *
     * @param inputType The type of input to convert
     * @param payloadValue The value to convert
     * @return Object The converted value
     */
    public static Object convertValueByType(String inputType, Object payloadValue) {
        if (inputType.equalsIgnorecase('address')) {
            Map<String, Object> addressData;
            if (payloadValue instanceof Map<String, Object>) {
                addressData = (Map<String, Object>) payloadValue;
            } else if (payloadValue instanceof List<Object>) {
                List<Object> convertHelper = (List<Object>) payloadValue;
                addressData = (Map<String, Object>) convertHelper[0];
            }
            //We translate the address when we save it, so we have to revert it back for usage
            return RI_AddressHelpers.translateFromPayload(addressData);
        } else if (inputType.equalsIgnorecase('date') || inputType.equalsIgnorecase('time')) {
            String dateValue = String.valueOf(payloadValue);
            Pattern patrn = Pattern.compile(RI_Utils.DATE_TIME_REGEX_PATTERN);
            Matcher matchr = patrn.matcher(dateValue);
            if (!matchr.matches()) {
                return RI_Utils.convertEpochStringToDate(dateValue);
            }
        } else if (inputType.equalsIgnoreCase('integer')) {
            // We need to return integer inputTypes as Strings to be able to load in 0 answer values
            return String.valueOf(payloadValue);
        } else if (inputType.equalsIgnoreCase('phone')) {
            String temp = String.valueOf(payloadValue);
            if (String.isNotBlank(temp)) {
                return RI_PhoneUtility.formatPhoneNumber(temp);
            }
        } else if (inputType.equalsIgnoreCase('boolean')) {
            String temp = String.valueOf(payloadValue);
            //Explicit with both use cases so we do not mistake a null for false
            if (temp.equalsIgnoreCase('YES')) {
                return true;
            } else if (temp.equalsIgnoreCase('NO')) {
                return false;
            }
        }
        return payloadValue;
    }

    /**
     * @description Converts a Salesforce field value to the appropriate type.
     * Handles date, integer, currency, and other types.
     *
     * @param inputType The type of input to convert
     * @param payloadValue The value to convert
     * @return Object The converted value
     */
    public static Object convertSalesforceFieldByType(String inputType, Object payloadValue) {
        if (inputType.equalsIgnoreCase('date')) {
            Date dateAnswer = Date.valueOf(payloadValue.toString());
            payloadValue = dateAnswer;
        } else if (inputType.equalsIgnoreCase('integer') || inputType.equalsIgnoreCase('currency')) {
            Decimal answer = Decimal.valueOf(String.valueOf(payloadValue));
            payloadValue = answer;
        } else {
            payloadValue = convertValueByType(inputType, payloadValue);
        }
        return payloadValue;
    }

    /**
     * @description Saves driver information from form entries to the database.
     * Creates or updates Driver__c records and associates them with the quote request.
     *
     * @param quoteRequest The Quote_Request__c record to associate drivers with
     * @param formEntries Map of form entries containing driver information
     * @throws AuraHandledException If there's an error during DML operations
     */
    public static void saveDriversForOpportunity(
        Quote_Request__c quoteRequest,
        Map<String, List<RI_QuestionWrapper>> formEntries
    ) {
        try {
            List<Driver__c> driversToUpsert = new List<Driver__c>();
            Id accountId = quoteRequest.Policy__r.VRNA__Account__c;
            Id policyId = quoteRequest.Policy__c;
            RI_LineOfBusinessType lob = RI_LineOfBusinessType.valueOf(quoteRequest.Line_of_Business_Type__c);
            List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(
                lob,
                RI_QuestionCategoryType.SAGE_DRIVER
            );
            List<Driver__c> driversOnAccount = RI_DriverSelector.getDriversForAccount(sfFields, accountId);

            if (driversOnAccount.isEmpty()) {
                // Loop through the answeredQuestions
                for (String entryNickname : formEntries.keySet()) {
                    Driver__c driver = new Driver__c();
                    driver.Account__c = quoteRequest.Policy__r.VRNA__Account__c;
                    List<RI_QuestionWrapper> answeredQuestions = formEntries.get(entryNickname);
                    for (RI_QuestionWrapper question : answeredQuestions) {
                        if (String.isNotBlank(question.sfObjectFieldSource) && question.answer != null) {
                            driver.put(
                                question.sfObjectFieldSource,
                                convertSalesforceFieldByType(question.inputType, question.answer)
                            );
                        }
                    }
                    driversToUpsert.add(driver);
                }
            } else {
                Map<String, Driver__c> driversByUniqueKey = new Map<String, Driver__c>();
                for (Driver__c driverOnAccount : driversOnAccount) {
                    if (String.isNotBlank(driverOnAccount.Unique_Key__c)) {
                        driversByUniqueKey.put(driverOnAccount.Unique_Key__c, driverOnAccount);
                    }
                }

                for (String entryNickname : formEntries.keySet()) {
                    Driver__c driver;
                    if (driversByUniqueKey.containsKey(entryNickname)) {
                        driver = driversByUniqueKey.get(entryNickname);
                    } else {
                        driver = new Driver__c();
                        driver.Account__c = quoteRequest.Policy__r.VRNA__Account__c;
                    }
                    // Now populate the fields on the Driver record
                    List<RI_QuestionWrapper> answeredQuestions = formEntries.get(entryNickname);
                    for (RI_QuestionWrapper question : answeredQuestions) {
                        if (String.isNotBlank(question.sfObjectFieldSource) && question.answer != null) {
                            driver.put(
                                question.sfObjectFieldSource,
                                convertSalesforceFieldByType(question.inputType, question.answer)
                            );
                        }
                    }
                    driversToUpsert.add(driver);
                }
            }

            if (!driversToUpsert.isEmpty()) {
                upsert driversToUpsert;

                enqueScheduleCreation(policyId, RI_SyncScheduleQueueable.ASSETS_TYPE_DRIVER, driversToUpsert);
            }

            // Now update the Quote Request with Driver Ids
            List<String> driverIds = new List<String>();
            for (Driver__c upsertedDriver : driversToUpsert) {
                driverIds.add(upsertedDriver.Id);
            }
            Set<String> uniqueDriverIds = new Set<String>(driverIds);
            quoteRequest.Drivers__c = String.join((Iterable<String>) uniqueDriverIds, ',');
            update quoteRequest;
        } catch (DMLException dmle) {
            Logger.error(dmle.getMessage(), dmle);
            Logger.saveLog();
            throw new AuraHandledException(ERROR_MESSAGE + Logger.getTransactionId());
        }
    }

    /**
     * @description Saves vehicle information from form entries to the database.
     * Creates or updates Vehicle__c records and associates them with the quote request.
     *
     * @param quoteRequest The Quote_Request__c record to associate vehicles with
     * @param formEntries Map of form entries containing vehicle information
     * @throws AuraHandledException If there's an error during DML operations
     */
    public static void saveVehiclesForOpportunity(
        Quote_Request__c quoteRequest,
        Map<String, List<RI_QuestionWrapper>> formEntries
    ) {
        try {
            List<Vehicle__c> vehiclesToUpsert = new List<Vehicle__c>();
            Id accountId = quoteRequest.Policy__r.VRNA__Account__c;
            Id policyId = quoteRequest.Policy__c;
            RI_LineOfBusinessType lob = RI_LineOfBusinessType.valueOf(quoteRequest.Line_of_Business_Type__c);
            List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(
                lob,
                RI_QuestionCategoryType.SAGE_VEHICLE
            );
            List<Vehicle__c> vehiclesOnAccount = RI_VehicleSelector.getVehiclesForAccount(sfFields, accountId);
            if (vehiclesOnAccount.isEmpty()) {
                // Loop through the formQuestions off of the answeredQuestions
                for (String entryNickname : formEntries.keySet()) {
                    Vehicle__c vehicle = new Vehicle__c();
                    vehicle.Account__c = accountId;
                    List<RI_QuestionWrapper> answeredQuestions = formEntries.get(entryNickname);
                    for (RI_QuestionWrapper question : answeredQuestions) {
                        if (String.isNotBlank(question.sfObjectFieldSource) && question.answer != null) {
                            vehicle.put(
                                question.sfObjectFieldSource,
                                convertSalesforceFieldByType(question.inputType, question.answer)
                            );
                        }
                    }
                    vehiclesToUpsert.add(vehicle);
                }
            } else {
                // Loop through and check nickname as the unique key
                Map<String, Vehicle__c> vehiclesByUniqueKey = new Map<String, Vehicle__c>();
                for (Vehicle__c vehicleOnAccount : vehiclesOnAccount) {
                    if (String.isNotBlank(vehicleOnAccount.Unique_Key__c)) {
                        vehiclesByUniqueKey.put(vehicleOnAccount.Unique_Key__c, vehicleOnAccount);
                    }
                }

                for (String entryNickname : formEntries.keySet()) {
                    Vehicle__c vehicle;
                    if (vehiclesByUniqueKey.containsKey(entryNickname)) {
                        // Use existing vehicle if nickname matches Unique Key
                        vehicle = vehiclesByUniqueKey.get(entryNickname);
                    } else {
                        vehicle = new Vehicle__c();
                        vehicle.Account__c = accountId;
                    }
                    List<RI_QuestionWrapper> answeredQuestions = formEntries.get(entryNickname);
                    for (RI_QuestionWrapper question : answeredQuestions) {
                        if (String.isNotBlank(question.sfObjectFieldSource) && question.answer != null) {
                            vehicle.put(
                                question.sfObjectFieldSource,
                                convertSalesforceFieldByType(question.inputType, question.answer)
                            );
                        }
                    }
                    vehiclesToUpsert.add(vehicle);
                }
            }

            if (!vehiclesToUpsert.isEmpty()) {
                try {
                    upsert vehiclesToUpsert;
                    // Populate Unique_Key__c after upsert
                    for (Integer i = 0; i < vehiclesToUpsert.size(); i++) {
                        vehiclesToUpsert[i].Unique_Key__c = vehiclesToUpsert[i].Id;
                    }
                    upsert vehiclesToUpsert;
                } catch (Exception e) {
                    for (Integer i = 0; i < e.getNumDml(); i++) {
                        List<String> validationErrorMessages = new List<String>();
                        if (StatusCode.FIELD_CUSTOM_VALIDATION_EXCEPTION == e.getDmlType(i)) {
                            validationErrorMessages.add(e.getDmlMessage(i));
                        }
                        Logger.error('DML operation failed on record: ' + e.getDmlMessage(i));
                        Logger.error('Failed on field(s): ' + e.getDmlFieldNames(i));
                        throw new AuraHandledException(String.join(validationErrorMessages, ','));
                    }
                }
                enqueScheduleCreation(policyId, RI_SyncScheduleQueueable.ASSETS_TYPE_VEHICLE, vehiclesToUpsert);
            }

            // Now update the Quote Request with Vehicle Ids
            List<String> vehicleIds = new List<String>();
            for (Vehicle__c upsertedVehicle : vehiclesToUpsert) {
                vehicleIds.add(upsertedVehicle.Id);
            }
            Set<String> uniqueVehicleIds = new Set<String>(vehicleIds);
            quoteRequest.Vehicles__c = String.join((Iterable<String>) uniqueVehicleIds, ',');
            update quoteRequest;
        } catch (DMLException dmle) {
            Logger.error(dmle.getMessage(), dmle);
            Logger.saveLog();
            throw new AuraHandledException(ERROR_MESSAGE + Logger.getTransactionId());
        }
    }

    static void enqueScheduleCreation(Id policyId, String assetsType, List<SObject> assetSObject) {
        RI_SyncScheduleQueueable scheduleQueue = new RI_SyncScheduleQueueable(policyId, assetsType, assetSObject);
        System.enqueueJob(scheduleQueue);
    }

    static String getObjectIdForType(String objType, Quote_Request__c qr) {
        switch on objType.toUppercase() {
            //commenting out see discription #VRNA-180
            //@Question: What happens here now?
            //Do we directly get the Account and Contact Id from the Policy__r
            when 'ACCOUNT' {
                return qr.Policy__r.VRNA__Account__c;
            }
            //when 'CONTACT' {
            //    return qr.Policy__r.Primary_Contact__c;
            //}
            when 'POLICY__C' {
                return qr.Policy__c;
            }
            when 'PROPERTY__C' {
                return qr.Property__c;
            }
            when 'VEHICLE__C', 'DRIVER__C' {
                return qr.Current_Asset__c;
            }
        }
        return null;
    }
}

/**
 * @description Helper class for RI_QuotingController that contains utility methods for quote processing.
 */
@SuppressWarnings('PMD.CognitiveComplexity')
public without sharing class RI_QuotingControllerHelper {
    /**
     * @description Fetches category information for a quote request
     * @param quoteRequestId The ID of the quote request
     * @return RI_QuotingController.OnloadWrapper Category information for the quote request
     */
    public static RI_QuotingController.OnloadWrapper fetchCategory(Id quoteRequestId) {
        Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];

        Map<String, List<RI_QuotingController.QuestionScreenWrapper>> lobToCategory = RI_QuotingController.getQuestionScreensList(
            quoteRequest
        );

        RI_QuotingController.OnloadWrapper returnWrapper = new RI_QuotingController.OnloadWrapper();
        returnWrapper.autoCategories = lobToCategory.get('AUTO');
        returnWrapper.homeCategories = lobToCategory.get('HOME');
        returnWrapper.floodCategories = lobToCategory.get('FLOOD');
        return returnWrapper;
    }

    /**
     * @description Recursively sets validation error messages for questions and their follow-up questions
     * @param questions List of questions to process
     * @param validationMessageMap Map of validation messages
     */
    public static void processQuestionValidation(
        List<RI_QuestionWrapper> questions,
        Map<String, String> validationMessageMap
    ) {
        if (questions == null) {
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
            Map<String, List<RI_QuestionWrapper>> multiFormEntriesMap = questionDto.formEntryMap;
            if (multiFormEntriesMap != null) {
                for (String formEntryNickName : multiFormEntriesMap.keySet()) {
                    processQuestionValidation(multiFormEntriesMap.get(formEntryNickName), validationMessageMap);
                }
            }
        }
    }

    /**
     * @description Checks if any question or its follow-up questions have validation messages
     * @param questions List of questions to check
     * @return boolean True if any validation messages exist
     */
    public static boolean checkForValidationMessages(List<RI_QuestionWrapper> questions) {
        if (questions == null) {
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
            Map<String, List<RI_QuestionWrapper>> multiFormEntriesMap = questionDto.formEntryMap;
            if (multiFormEntriesMap != null) {
                for (String formEntryNickName : multiFormEntriesMap.keySet()) {
                    if (checkForValidationMessages(multiFormEntriesMap.get(formEntryNickName))) {
                        return true;
                    }
                }
            }
        }

        return false;
    }

    /**
     * @description Filters a list of question wrappers to remove duplicates
     * @param source List of question wrappers to filter
     * @return List<RI_QuestionWrapper> Filtered list of unique question wrappers
     */
    public static List<RI_QuestionWrapper> filterQuestionWrapper(List<RI_QuestionWrapper> source) {
        Map<String, RI_QuestionWrapper> questionMap = new Map<String, RI_QuestionWrapper>();

        for (RI_QuestionWrapper questionDto : source) {
            //case for the parent question for follow up questions...
            if (questionDto.hasFollowUp && questionDto.followUps != null && questionDto.followUps.size() > 0) {
                if (questionMap.containsKey(questionDto.questionId)) {
                    continue;
                } else {
                    questionMap.put(questionDto.questionId, questionDto);
                }
            }
            // case for the follow up questions...
            else if (questionDto.controllingQuestions != null && questionDto.controllingQuestions.size() > 0) {
                if (!questionMap.containsKey(questionDto.controllingQuestions[0])) {
                    questionMap.put(questionDto.questionId, questionDto);
                }
            }
            // for other case.
            else {
                if (!questionMap.containsKey(questionDto.questionId)) {
                    questionMap.put(questionDto.questionId, questionDto);
                }
            }
        }

        return questionMap.values();
    }

    /**
     * @description Retrieves the line of business type for a given policy type
     * @param policyType The policy type to get the line of business for
     * @return String The line of business type
     */
    public static String getLineOfBusiness(String policyType) {
        Quote_Lob_Mapper__mdt quoteLobMapper = null;
        try {
            if (Test.isRunningTest()) {
                quoteLobMapper = RI_TestUtility.createQuoteLobMapper(policyType);
            } else {
                if (!Quote_Lob_Mapper__mdt.SObjectType.getDescribe().isAccessible()) {
                    throw new AuraHandledException('Insufficient permissions to access quote LOB mapper.');
                }
                quoteLobMapper = [
                    SELECT Line_of_Business__c
                    FROM Quote_Lob_Mapper__mdt
                    WHERE Policy_Type__c = :policyType
                    LIMIT 1
                ];
            }
            return quoteLobMapper != null ? quoteLobMapper.Line_of_Business__c : null;
        } catch (Exception e) {
            Logger.error('Error getting Line of Business: ' + e.getMessage(), e);
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Populates address fields on a property schedule object
     * @param prop The property schedule object to populate
     * @param addressData Map containing address data
     */
    public static void populateAddressFieldsOnProp(VRNA__PL_Schedule__c prop, Map<String, String> addressData) {
        if (String.isBlank(prop.VRNA__Location_PhysicalAddress_CityName__c)) {
            prop.VRNA__Location_PhysicalAddress_CityName__c = addressData.get('city');
        }
        if (String.isBlank(prop.VRNA__Location_PhysicalAddress_LineOne__c)) {
            prop.VRNA__Location_PhysicalAddress_LineOne__c = addressData.get('street');
        }
        if (String.isBlank(prop.VRNA__Location_PhysicalAddress_StateOrProvince__c)) {
            prop.VRNA__Location_PhysicalAddress_StateOrProvince__c = addressData.get('stateCode');
        }
        if (String.isBlank(prop.VRNA__Location_PhysicalAddress_PostalCode__c)) {
            prop.VRNA__Location_PhysicalAddress_PostalCode__c = addressData.get('postalCode');
        }
        if (String.isBlank(prop.VRNA__Location_PhysicalAddress_CountyName__c)) {
            prop.VRNA__Location_PhysicalAddress_CountyName__c = addressData.get('county');
        }
    }

    /**
     * @description Populates address fields on a property object
     * @deprecated Use populateAddressFieldsOnProp(VRNA__PL_Schedule__c, Map<String, String>) instead
     * @param prop The property object to populate
     * @param addressData Map containing address data
     */
    public static void populateAddressFieldsOnProp(Property__c prop, Map<String, String> addressData) {
        if (String.isBlank(prop.Property_Street__c)) {
            prop.Property_Street__c = addressData.get('street');
        }
        if (String.isBlank(prop.Property_City__c)) {
            prop.Property_City__c = addressData.get('city');
        }
        if (String.isBlank(prop.Property_State__c)) {
            prop.Property_State__c = addressData.get('stateCode');
        }
        if (String.isBlank(prop.Property_Country__c)) {
            prop.Property_Country__c = addressData.get('country');
        }
        if (String.isBlank(prop.Property_Postal_Code__c)) {
            prop.Property_Postal_Code__c = addressData.get('postalCode');
        }
        if (String.isBlank(prop.Property_County__c)) {
            prop.Property_County__c = addressData.get('county');
        }
        if (prop.Latitude_Longitude__c != null) {
            Decimal latitude = Decimal.valueOf(addressData.get('latitude'));
            prop.Latitude_Longitude__Latitude__s = latitude;
            Decimal longitude = Decimal.valueOf(addressData.get('longitude'));
            prop.Latitude_Longitude__Longitude__s = longitude;
        }
    }

    /**
     * @description Extracts asset name from JSON payload
     * @param jsonPayload The JSON payload containing asset information
     * @return String Formatted string containing asset names
     */
    public static String getAssetName(String jsonPayload) {
        Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(jsonPayload);
        List<Map<String, Object>> drivers = RI_QuotingHelper.getListFromPayload(
            (Map<String, Object>) payload.get(RI_QuotingController.POLICY_DATA_KEY),
            'drivers[0]'
        );
        List<Map<String, Object>> vehicles = RI_QuotingHelper.getListFromPayload(
            (Map<String, Object>) payload.get(RI_QuotingController.POLICY_DATA_KEY),
            'vehicles[0]'
        );
        String assetName = '';
        if (!drivers.isEmpty()) {
            for (Map<String, Object> dr : drivers) {
                assetName += 'Driver: ' + dr.get('surname') + ', ' + dr.get('givenName') + '\n';
            }
        }
        if (!vehicles.isEmpty()) {
            for (Map<String, Object> ve : vehicles) {
                if (ve.containsKey('vehicleIdentificationNumber')) {
                    assetName += 'Vehicle: ' + ve.get('vehicleIdentificationNumber') + '\n';
                } else if (ve.containsKey('modelYear')) {
                    assetName +=
                        'Vehicle: ' +
                        ve.get('modelYear') +
                        ', ' +
                        ve.get('make') +
                        ', ' +
                        ve.get('model') +
                        '\n';
                }
            }
        }
        return assetName;
    }
}

public with sharing class RI_CoverageMapperUtility {
    // param: prefill value
    // param: questionId
    // param:question Map
    // calculated: dependentQuestionWrapper => for Percentage fields
    // static map: questionId => Dependent Question Wrapper.

    public enum SF_DATA_TYPE {
        PERCENTAGE_TYPE,
        LIST_TYPE,
        CURRENCY_TYPE,
        BOOLEAN_TYPE // @TODO: Need further requirements to handle Boolean type
    }

    public static final Map<String, String> DEPENDENT_QUESTION_MAP = new Map<String, String>();

    static {
        // dependent question id for percentage type
        DEPENDENT_QUESTION_MAP.put(SF_DATA_TYPE.PERCENTAGE_TYPE.name(), 'SAGEPLHOME0106');
    }

    public static List<String> getAllDependentQuestionIds() {
        return DEPENDENT_QUESTION_MAP.values();
    }


    public static String transformSalesforceToQuotingToolValue(String prefillValue, String questionId, Map<String, RI_QuestionWrapper> questionMap) {
        RI_QuestionWrapper questionWrapperToPrefill = questionMap.get(questionId);
        
        String inputType = questionWrapperToPrefill.inputType;
        if(inputType == null){
            return prefillValue;
        }

        inputType = buildInputType(inputType);

        SF_DATA_TYPE inputTypeEnum = SF_DATA_TYPE.valueOf(inputType);
        
        switch on inputTypeEnum {
            when PERCENTAGE_TYPE {
                return handlePercentageType(prefillValue, questionWrapperToPrefill, questionMap);
            }
            when LIST_TYPE {
                return handleListType(prefillValue, questionWrapperToPrefill);
            }
            when BOOLEAN_TYPE {
                return handleBooleanType(prefillValue);
            }
            when CURRENCY_TYPE {
                return prefillValue;
            }
            when else {
                return prefillValue;
            }
        }
    }

    public static String handleListType(String prefillValue,RI_QuestionWrapper questionWrapperToPrefill) {
        List<RI_ChoiceWrapper> choices = questionWrapperToPrefill.choices;

                // get the choices values.
                List<String> choicesValues = new List<String>();
                for (RI_ChoiceWrapper choice : choices) {
                    choicesValues.add(choice.code);
                }

                // if there is an exact match, return the prefill value.
                if(choicesValues.contains(prefillValue)){
                    return prefillValue;
                }

                // if there is no exact match, get the nearest match.
        return findNearestChoice(prefillValue, choicesValues);
    }

    public static String handleBooleanType(String prefillValue) {
        //@TODO: Need further requirements for Boolean type
        List<String> trueValues = new List<String>{'true','yes','1'};
        List<String> falseValues = new List<String>{'false','no','0'};
        if(trueValues.contains(prefillValue.toLowerCase())){
            return 'true';
        }
        if(falseValues.contains(prefillValue.toLowerCase())){
            return 'false';
        }
        return null;
    }


    public static String findNearestChoice(String input, List<String> choices) {
        if (String.isBlank(input)){
            return null;
        }

        // Split input value (e.g., "24000,300" => [24000, 300])
        List<String> inputParts = input.split(',');
        if (inputParts.size() != 2){
            return null;
        }

        Integer inputValue1 = Integer.valueOf(inputParts[0]);
        Integer inputValue2 = Integer.valueOf(inputParts[1]);

        Integer minDistance = 2147483647; // max integer value
        String nearestChoice;

        for (String choice : choices) {
            if (!choice.contains(',')){
                continue;
            }

            List<String> parts = choice.split(',');
            if (parts.size() != 2){
                continue;
            }

            Integer choiceVal1 = Integer.valueOf(parts[0]);
            Integer choiceVal2 = Integer.valueOf(parts[1]);

            Integer distance = Math.abs(inputValue1 - choiceVal1) + Math.abs(inputValue2 - choiceVal2);

            if (distance < minDistance) {
                minDistance = distance;
                nearestChoice = choice;
            }
        }

        return nearestChoice;
    }

    public static String handlePercentageType(String prefillValue,RI_QuestionWrapper questionWrapperToPrefill, Map<String, RI_QuestionWrapper> questionMap) {
        String inputType = buildInputType(questionWrapperToPrefill.inputType);
        String dependentQuestionId = DEPENDENT_QUESTION_MAP.get(inputType);
        RI_QuestionWrapper dependentQuestionWrapper = questionMap.get(dependentQuestionId);
        if (dependentQuestionWrapper != null) {
            Object totalValue = dependentQuestionWrapper.answer;
            if(totalValue == null){
                return null;
            }
            String totalValueString = String.valueOf(totalValue);
            Integer percentage = convertToPercentage(prefillValue, totalValueString);

            Integer maxPercentage = questionWrapperToPrefill.maxValue;
            Integer minPercentage = questionWrapperToPrefill.minValue;
            //if the percentage is greater than the max percentage, set the percentage to the max percentage
            if (percentage > maxPercentage) {
                percentage = maxPercentage;
            }
            //if the percentage is less than the min percentage, set the percentage to the min percentage
            if (percentage < minPercentage) {
                percentage = minPercentage;
            }
            //if the percentage is not a valid percentage, return null
            if (percentage == null) {
                return null;
            }
            return String.valueOf(percentage);
        }
        return prefillValue; // Return original value if dependent question is not found
    }
    
    public static Integer convertToPercentage(String value, String totalValue) {
        // Check for null or empty inputs
        if (String.isBlank(totalValue) ||  String.isBlank(value)) {
            return null;
        }
        
        // Convert to decimal for accurate division
        Decimal valueDec = Decimal.valueOf(value);
        Decimal totalValueDec = Decimal.valueOf(totalValue);
        
        // Check for division by zero
        if (totalValueDec == 0) {
            return null;
        }
        
        // Calculate percentage and round to nearest integer
        return ((valueDec / totalValueDec) * 100).round().intValue();
    }

    public static String buildInputType(String inputType) {
        return inputType.toUpperCase() + '_TYPE';
    }

}



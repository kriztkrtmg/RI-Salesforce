/**
 * @description A helper class containing static methods to handle the complex logic of building a quote submission payload from questions.
 * @author Tridev Rai
 * @date 2025-06-24
 */
public class RI_PayloadBuilderHelper {
    final static Map<String, String> QUESTION_PATH_TO_NODE_NAME = new Map<String, String>{
        'addDriver' => 'drivers',
        'addVehicle' => 'vehicles',
        'addAccidentViolation' => 'accidentViolations'
    };
    final static List<String> NODE_NAMES_FOR_IDS = new List<String>{ 'vehicles', 'drivers' };
    final static String MAILING_ADDRESS_TYPE_CODE = 'MAILING_ADDRESS';

    /**
     * @description Orchestrates the construction of the final payload map from a list of questions.
     *              It initializes the payload, processes simple and form-based questions, and returns the result.
     * @param questions The list of question wrappers to process.
     * @param existingData An optional map of existing data to build upon.
     * @return A map representing the complete quote submission payload derived from the questions.
     */
    public static Map<String, Object> buildQuoteSubmissionFromQuestions(
        List<RI_QuestionWrapper> questions,
        Map<String, Object> existingData
    ) {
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
                RI_FormProcessorHelper.processFormQuestion(currentQuestion, finalPayload, existingData);
            }
        }
        return finalPayload;
    }

    /**
     * @description Extracts the dwelling limit from the list of questions and handles multi-select path adjustments.
     * @param questions The list of question wrappers.
     * @return The dwelling limit value.
     */
    private static Double getDwellingLimit(List<RI_QuestionWrapper> questions) {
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
    private static void processSimpleQuestion(
        RI_QuestionWrapper question,
        Map<String, Object> payload,
        Double dwellingLimit
    ) {
        Object questionAnswer = getQuestionAnswer(question, dwellingLimit);
        String[] pathParts = question.acordPath.split('\\.');
        payload.putAll(RI_NodeTraversalHelper.traverseNodePath(new List<String>(pathParts), questionAnswer, payload));
    }

    /**
     * @description Determines the correct value for a question's answer based on its type and special handling rules.
     * @param question The question wrapper.
     * @param dwellingLimit The dwelling limit for percentage-based calculations.
     * @return The processed answer object.
     */
    private static Object getQuestionAnswer(RI_QuestionWrapper question, Double dwellingLimit) {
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
     * @description Determines if a question can be processed based on its properties.
     * @param question The RI_QuestionWrapper to check.
     * @return True if the question has a path, an answer, and is not a form question; false otherwise.
     */
    static Boolean canProcessQuestion(RI_QuestionWrapper question) {
        return String.isNotBlank(question.acordPath) && //need a path to write the data to
            question.answer != null && //need an answer for the question
            !question.hasFormQuestions; // Special handling for the form questions as they can have multiple entries
    }

    /**
     * @description Converts a raw answer object to the appropriate data type or format based on the question's input type.
     * @param answer The raw answer value from the question.
     * @param questionType The input type of the question (e.g., 'date', 'address', 'year').
     * @return The converted answer object, or the original object if no specific conversion is needed.
     */
    public static Object convertAnswerForType(Object answer, String questionType) {
        if (questionType.equalsIgnorecase('date') && (answer instanceof String)) {
            return RI_Utils.convertDateStringToEpochLong((String) answer);
        } else if (questionType.equalsIgnorecase('address')) {
            if (answer instanceof Map<Object, Object>) {
                Map<Object, Object> answerConverted = (Map<Object, Object>) answer;
                // Taking out 'County' so that EZLynx does not reject the county entered for rating.
                String county = (String) answerConverted.get('county');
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
        } else if (questionType.equalsIgnorecase('year') && (answer instanceof String)) {
            return Integer.valueOf((String) answer);
        } else if (questionType.equalsIgnorecase('phone')) {
            return RI_PhoneUtility.stripFormatting((String) answer);
        }
        return answer;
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

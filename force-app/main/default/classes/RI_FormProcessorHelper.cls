/**
 * @description A helper class to handle all logic for processing questions that contain forms.
 * @author Tridev Rai
 * @date 2025-06-24
 */
public class RI_FormProcessorHelper {
    final static Map<String, String> QUESTION_PATH_TO_NODE_NAME = new Map<String, String>{
        'addDriver' => 'drivers',
        'addVehicle' => 'vehicles',
        'addAccidentViolation' => 'accidentViolations'
    };
    final static List<String> NODE_NAMES_FOR_IDS = new List<String>{ 'vehicles', 'drivers' };

    /**
     * @description Processes a question that contains a form with multiple entries.
     * @param question The form question wrapper.
     * @param payload The main payload map to update.
     * @param existingData The existing data map to reference.
     */
    public static void processFormQuestion(
        RI_QuestionWrapper question,
        Map<String, Object> payload,
        Map<String, Object> existingData
    ) {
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
     * @description A wrapper class to hold the state for processing a single form entry.
     */
    private class FormEntryState {
        List<RI_QuestionWrapper> formEntry;
        Map<String, Object> currentQuestionMap;
        String currentNodeName;
        Integer entryIndex;

        /**
         * @description Sets the form entry questions.
         * @param formEntry The list of question wrappers for the entry.
         * @return The instance of the state object for chaining.
         */
        public FormEntryState withFormEntry(List<RI_QuestionWrapper> formEntry) {
            this.formEntry = formEntry;
            return this;
        }

        /**
         * @description Sets the map of existing data for the parent question.
         * @param qMap The map of existing data.
         * @return The instance of the state object for chaining.
         */
        public FormEntryState withCurrentQuestionMap(Map<String, Object> qMap) {
            this.currentQuestionMap = qMap;
            return this;
        }

        /**
         * @description Sets the ACORD node name for the parent question.
         * @param name The ACORD node name.
         * @return The instance of the state object for chaining.
         */
        public FormEntryState withCurrentNodeName(String name) {
            this.currentNodeName = name;
            return this;
        }

        /**
         * @description Sets the index of the current entry.
         * @param index The entry index.
         * @return The instance of the state object for chaining.
         */
        public FormEntryState withEntryIndex(Integer index) {
            this.entryIndex = index;
            return this;
        }
    }

    /**
     * @description Builds the list of entries for a form question by processing each entry.
     * @param question The form question wrapper.
     * @param currentQuestionMap A map of the current question's existing data.
     * @return A list of maps, where each map is a single form entry.
     */
    private static List<Map<String, Object>> buildFormEntries(
        RI_QuestionWrapper question,
        Map<String, Object> currentQuestionMap
    ) {
        List<Map<String, Object>> allEntries = new List<Map<String, Object>>();
        Integer formEntryCounter = 1;
        String currentNodeName = QUESTION_PATH_TO_NODE_NAME.get(question.acordPath);

        for (List<RI_QuestionWrapper> formEntry : question.formEntries) {
            FormEntryState state = new FormEntryState()
                .withFormEntry(formEntry)
                .withCurrentQuestionMap(currentQuestionMap)
                .withCurrentNodeName(currentNodeName)
                .withEntryIndex(formEntryCounter);
            Map<String, Object> processedEntry = processSingleFormEntry(state);
            allEntries.add(processedEntry);
            formEntryCounter++;
        }
        return allEntries;
    }

    /**
     * @description Processes a single entry within a form, including its sub-questions and data merging.
     * @param state The state object for the form entry being processed.
     * @return A map representing the processed form entry.
     */
    private static Map<String, Object> processSingleFormEntry(FormEntryState state) {
        Map<String, Object> temp = processSubQuestions(state.formEntry);

        if (NODE_NAMES_FOR_IDS.contains(state.currentNodeName)) {
            temp.put('id', String.valueOf(state.entryIndex));
        }

        mergeWithExistingData(temp, state.currentQuestionMap);

        return temp;
    }

    /**
     * @description Merges keys from an existing data map into a target map if they don't already exist.
     * @param targetMap The map to merge data into.
     * @param existingData The map containing the data to merge.
     */
    private static void mergeWithExistingData(Map<String, Object> targetMap, Map<String, Object> existingData) {
        for (String existingKey : existingData.keySet()) {
            if (!targetMap.containsKey(existingKey)) {
                targetMap.put(existingKey, existingData.get(existingKey));
            }
        }
    }

    /**
     * @description Processes the sub-questions within a single form entry.
     * @param formEntry A list of sub-question wrappers for one entry.
     * @return A map representing the payload for a single form entry.
     */
    private static Map<String, Object> processSubQuestions(List<RI_QuestionWrapper> formEntry) {
        Map<String, Object> temp = new Map<String, Object>();
        for (RI_QuestionWrapper subQuestion : formEntry) {
            if (subQuestion.hasFormQuestions) {
                processNestedForm(subQuestion, temp);
            } else {
                processSimpleSubQuestion(subQuestion, temp);
            }
        }
        return temp;
    }

    /**
     * @description Processes a simple (non-form) sub-question within a form entry.
     * @param subQuestion The question wrapper to process.
     * @param temp The payload map for the current form entry to update.
     */
    private static void processSimpleSubQuestion(RI_QuestionWrapper subQuestion, Map<String, Object> temp) {
        if (subQuestion.acordPath != null) {
            List<String> modAcordPath = new List<String>(subQuestion.acordPath.split('\\.'));
            if (modAcordPath.size() > 1) {
                modAcordPath.remove(0);
            }
            Object subQA = RI_PayloadBuilderHelper.convertAnswerForType(subQuestion.answer, subQuestion.inputType);
            temp.putAll(RI_NodeTraversalHelper.traverseNodePath(modAcordPath, subQA, temp));
        }
    }

    /**
     * @description Processes a nested form within a form entry.
     * @param subQuestion The nested form question wrapper.
     * @param temp The payload map for the current form entry to update.
     */
    private static void processNestedForm(RI_QuestionWrapper subQuestion, Map<String, Object> temp) {
        String subQuestionNodeName = QUESTION_PATH_TO_NODE_NAME.get(subQuestion.acordPath);
        List<Map<String, Object>> allSubFormEntries = new List<Map<String, Object>>();
        for (List<RI_QuestionWrapper> subFormEntries : subQuestion.formEntries) {
            Map<String, Object> tempSubform = buildSingleSubFormEntry(subFormEntries, subQuestionNodeName);
            allSubFormEntries.add(tempSubform);
        }
        temp.put(subQuestionNodeName, allSubFormEntries);
    }

    /**
     * @description Builds the payload for a single entry of a nested sub-form.
     * @param subFormEntryQuestions The list of question wrappers for the single nested entry.
     * @param subQuestionNodeName The ACORD node name for the parent sub-question.
     * @return A map representing the processed nested form entry.
     */
    private static Map<String, Object> buildSingleSubFormEntry(
        List<RI_QuestionWrapper> subFormEntryQuestions,
        String subQuestionNodeName
    ) {
        Map<String, Object> tempSubform = new Map<String, Object>();
        for (RI_QuestionWrapper subFormEntry : subFormEntryQuestions) {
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
            Object subQA = RI_PayloadBuilderHelper.convertAnswerForType(subFormEntry.answer, subFormEntry.inputType);
            tempSubform.putAll(RI_NodeTraversalHelper.traverseNodePath(modAcordPath, subQA, tempSubform));
        }
        return tempSubform;
    }
}

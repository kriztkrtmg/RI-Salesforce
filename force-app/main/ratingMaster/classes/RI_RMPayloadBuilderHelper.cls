/**
 * Cloned from RI_PayloadBuilderHelper for ratingMaster independence.
 * Processes questions into nested payload, deep merge, answer type conversion.
 */
public class RI_RMPayloadBuilderHelper {
    final static Map<String, String> QUESTION_PATH_TO_NODE_NAME = new Map<String, String>{
        'addDriver' => 'drivers',
        'addVehicle' => 'vehicles',
        'addAccidentViolation' => 'accidentViolations'
    };
    final static List<String> NODE_NAMES_FOR_IDS = new List<String>{ 'vehicles', 'drivers' };
    final static String MAILING_ADDRESS_TYPE_CODE = 'MAILING_ADDRESS';

    /**
     * Orchestrates building the payload map from answered questions.
     */
    public static Map<String, Object> buildQuoteSubmissionFromQuestions(
        List<RI_RMQuestionWrapper> questions,
        Map<String, Object> existingData
    ) {
        Map<String, Object> finalPayload = new Map<String, Object>();
        if (existingData != null && !existingData.isEmpty()) {
            finalPayload = existingData;
        }

        Double dwellingLimit = getDwellingLimit(questions);

        // Clear driverVehicles before re-processing to prevent append duplication.
        // The array-path traversal appends to existing arrays, so without clearing,
        // each save cycle duplicates the driver-vehicle mappings.
        for (RI_RMQuestionWrapper q : questions) {
            if (q.questionId == RI_QIDs.QUESTION_ID_DRIVER_TO_VEHICLE) {
                finalPayload.remove('driverVehicles');
                break;
            }
        }

        for (RI_RMQuestionWrapper currentQuestion : questions) {
            if (canProcessQuestion(currentQuestion)) {
                processSimpleQuestion(currentQuestion, finalPayload, dwellingLimit);
            }
            if (currentQuestion.hasFormQuestions && currentQuestion.formEntries != null) {
                processFormQuestion(currentQuestion, finalPayload, existingData);
            }
        }
        return finalPayload;
    }

    private static Double getDwellingLimit(List<RI_RMQuestionWrapper> questions) {
        Double dwellingLimit = 0;
        for (RI_RMQuestionWrapper questionWrapper : questions) {
            if (questionWrapper.questionId == RI_QIDs.QUESTION_ID_DWELLING_LIMIT && questionWrapper.answer != null) {
                dwellingLimit = Double.valueOf(questionWrapper.answer);
                break;
            }
            // Multi-select questions write the whole array at the path minus its
            // trailing [index] segment. Phoenix uses [0], [$], [] interchangeably
            // across LOBs, so strip any bracketed suffix — not just [0].
            if (questionWrapper.isMultiSelect && questionWrapper.acordPath != null) {
                Integer bracketIdx = questionWrapper.acordPath.lastIndexOf('[');
                if (bracketIdx >= 0 && questionWrapper.acordPath.endsWith(']')) {
                    questionWrapper.acordPath = questionWrapper.acordPath.substring(0, bracketIdx);
                }
            }
        }
        return dwellingLimit;
    }

    private static void processSimpleQuestion(
        RI_RMQuestionWrapper question,
        Map<String, Object> payload,
        Double dwellingLimit
    ) {
        // Cleared answer (UI emptied a previously-stored value): remove the key
        // so resume / Phoenix /validations / validateAllHeaders see "not answered"
        // instead of the stale prior value.
        if (String.isBlank(question.answer)) {
            clearPath(payload, question.acordPath);
            return;
        }
        Object questionAnswer = getQuestionAnswer(question, dwellingLimit);
        String[] pathParts = question.acordPath.split('\\.');
        payload.putAll(RI_NodeTraversalHelper.traverseNodePath(new List<String>(pathParts), questionAnswer, payload));
    }

    /**
     * Removes the leaf key at acordPath from the nested payload.
     * Mirrors the descent pattern in RI_RatingMasterQuestionService.getNestedValue:
     * handles dot-separated keys with optional [idx] array segments. A trailing
     * [idx] on the leaf (multi-select questions write the entire array at the
     * path minus the suffix) is stripped so we remove the whole array key, same
     * as the read side does in overrideSingleAnswer. No-op when any intermediate
     * node is missing or not a map.
     */
    @TestVisible
    private static void clearPath(Map<String, Object> root, String acordPath) {
        if (root == null || String.isBlank(acordPath)) {
            return;
        }
        List<String> parts = acordPath.split('\\.');
        Object current = root;
        for (Integer i = 0; i < parts.size() - 1; i++) {
            if (!(current instanceof Map<String, Object>)) {
                return;
            }
            String segment = parts[i];
            String key = segment;
            Integer arrayIndex = null;
            if (segment.contains('[')) {
                key = segment.substringBefore('[');
                arrayIndex = Integer.valueOf(segment.substringBetween('[', ']'));
            }
            Map<String, Object> asMap = (Map<String, Object>) current;
            if (!asMap.containsKey(key)) {
                return;
            }
            current = asMap.get(key);
            if (arrayIndex != null) {
                if (!(current instanceof List<Object>)) {
                    return;
                }
                List<Object> arr = (List<Object>) current;
                if (arrayIndex >= arr.size()) {
                    return;
                }
                current = arr[arrayIndex];
            }
        }
        if (!(current instanceof Map<String, Object>)) {
            return;
        }
        String leaf = parts[parts.size() - 1];
        // Multi-select acordPaths end in [idx] but the array lives at the
        // bracket-stripped key — drop the suffix so we remove the whole array.
        if (leaf.contains('[')) {
            leaf = leaf.substringBefore('[');
        }
        ((Map<String, Object>) current).remove(leaf);
    }

    private static Object getQuestionAnswer(RI_RMQuestionWrapper question, Double dwellingLimit) {
        if (RI_RMQuestionWrapperHelper.QUESTION_IDS_FOR_PERCENTAGE_OVERRIDE.contains(question.questionId)) {
            Decimal pct = Decimal.valueOf(question.answer);
            return (pct * Decimal.valueOf(dwellingLimit)).divide(100, 2, RoundingMode.HALF_UP);
        } else if (question.questionId == RI_QIDs.QUESTION_ID_DRIVER_TO_VEHICLE) {
            List<String> splitAcordPath = question.acordPath.split('\\.');
            question.acordPath = splitAcordPath[0];
            return new Map<String, Object>{
                'driverId' => question.answer,
                'vehicleId' => question.relatedSubheaderCode
            };
        }
        Object answer = convertAnswerForType(question.answer, question.inputType);
        // Phoenix expects multi-select answers as a JSON array (e.g. discountsThatApply).
        // The UI stores them as a single string (or a comma-joined string when more than
        // one option is allowed), so normalize to a list here.
        if (question.isMultiSelect) {
            return wrapAsList(answer);
        }
        return answer;
    }

    // Phoenix expects certain fields as JSON arrays (e.g. discountsThatApply).
    // QRs written before the multi-select serialization fix may still hold these
    // as VALUE_STRING in JSON_Payload__c and blow up at /questions/follow-up or
    // /categories/{cat}/questions. Coerce known paths defensively when the
    // payload is re-serialized for an outbound Phoenix call.
    @TestVisible
    private static final List<List<String>> KNOWN_MULTISELECT_PATHS = new List<List<String>>{
        new List<String>{ 'policyData', 'discount', 'discountsThatApply' }
    };

    public static void normalizeKnownMultiSelectPaths(Map<String, Object> payload) {
        if (payload == null) {
            return;
        }
        for (List<String> path : KNOWN_MULTISELECT_PATHS) {
            coerceStringToList(payload, path);
        }
    }

    private static void coerceStringToList(Map<String, Object> root, List<String> path) {
        if (root == null || path == null || path.isEmpty()) {
            return;
        }
        Map<String, Object> parent = root;
        for (Integer i = 0; i < path.size() - 1; i++) {
            Object next = parent.get(path[i]);
            if (!(next instanceof Map<String, Object>)) {
                return;
            }
            parent = (Map<String, Object>) next;
        }
        String leaf = path[path.size() - 1];
        Object val = parent.get(leaf);
        if (!(val instanceof String)) {
            return;
        }
        parent.put(leaf, wrapAsList(val));
    }

    private static List<Object> wrapAsList(Object answer) {
        List<Object> result = new List<Object>();
        if (answer == null) {
            return result;
        }
        if (answer instanceof List<Object>) {
            return (List<Object>) answer;
        }
        if (answer instanceof String) {
            String s = (String) answer;
            if (String.isBlank(s)) {
                return result;
            }
            for (String v : s.split(',')) {
                String trimmed = v.trim();
                if (String.isNotBlank(trimmed)) {
                    result.add(trimmed);
                }
            }
            return result;
        }
        result.add(answer);
        return result;
    }

    static Boolean canProcessQuestion(RI_RMQuestionWrapper question) {
        return String.isNotBlank(question.acordPath) && !question.hasFormQuestions;
    }

    /**
     * Converts a raw answer to the appropriate type based on inputType.
     * Dates → epoch, addresses → ACORD structure, years → integer, phones → stripped.
     */
    public static Object convertAnswerForType(Object answer, String questionType) {
        if (answer == null || String.isBlank(questionType)) {
            return answer;
        }
        if (questionType.equalsIgnoreCase('date') && (answer instanceof String)) {
            String dateStr = (String) answer;
            // Already an epoch number (from previous save) — pass through
            if (dateStr.isNumeric()) {
                return Long.valueOf(dateStr);
            }
            return RI_Utils.convertDateStringToEpochLong(dateStr);
        } else if (questionType.equalsIgnoreCase('address')) {
            // RI_RMQuestionWrapper.answer is typed String, so the LWC stringifies
            // the readonly address before sending. Accept both the legacy Map
            // form and the JSON-string form here.
            Map<String, Object> answerConverted;
            if (answer instanceof Map<String, Object>) {
                answerConverted = (Map<String, Object>) answer;
            } else if (answer instanceof Map<Object, Object>) {
                Map<Object, Object> rawMap = (Map<Object, Object>) answer;
                answerConverted = new Map<String, Object>();
                for (Object k : rawMap.keySet()) {
                    answerConverted.put(String.valueOf(k), rawMap.get(k));
                }
            } else if (answer instanceof String && String.isNotBlank((String) answer)) {
                try {
                    answerConverted = (Map<String, Object>) JSON.deserializeUntyped((String) answer);
                } catch (Exception e) {
                    return answer;
                }
            }
            if (answerConverted != null) {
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
        } else if (questionType.equalsIgnoreCase('year') && (answer instanceof String)) {
            return Integer.valueOf((String) answer);
        } else if (questionType.equalsIgnoreCase('phone')) {
            return RI_PhoneUtility.stripFormatting((String) answer);
        }
        return answer;
    }

    /**
     * After a Prism submission, JSON_Payload__c is in the prism-next shape
     * (statusOfTransaction at root, policyData nested under the LOB section).
     * Phoenix and the legacy answer-merge logic expect a flat shape.
     *
     * If a partial flat policyData is also present (e.g. from a saveAnswers run
     * after the submit), this preserves both: the LOB-nested policyData is the
     * base, and the flat one wins on conflict.
     */
    public static void unwrapPrismNextShape(Map<String, Object> payload, String lobValue) {
        if (payload == null) {
            return;
        }
        payload.remove('statusOfTransaction');
        if (String.isBlank(lobValue)) {
            return;
        }
        String lobSection = lobValue.toLowerCase();
        Object lobObj = payload.get(lobSection);
        if (!(lobObj instanceof Map<String, Object>)) {
            return;
        }
        Map<String, Object> lobMap = (Map<String, Object>) lobObj;
        Object lobPolicyData = lobMap.get('policyData');
        if (lobPolicyData instanceof Map<String, Object>) {
            Object existingFlat = payload.get('policyData');
            if (existingFlat instanceof Map<String, Object>) {
                payload.put(
                    'policyData',
                    deepMerge((Map<String, Object>) lobPolicyData, (Map<String, Object>) existingFlat)
                );
            } else {
                payload.put('policyData', lobPolicyData);
            }
        }
        payload.remove(lobSection);
    }

    private static final Set<String> FLOOD_DWELL_ADDRESS_KEYS = new Set<String>{
        'line1',
        'line2',
        'city',
        'county',
        'postalCode',
        'stateOrProvinceCode',
        'typeCode'
    };

    /**
     * Ensures `policyData.dwell.location.address` exists on the (flat-shape) payload sent
     * to Phoenix for Flood. Phoenix's Flood question validator rejects calls without it
     * (e.g. typeCode is required). Copies missing keys from the root `address` block and
     * falls back to MAILING_ADDRESS for typeCode so the validator is always satisfied.
     */
    public static void ensureFloodDwellLocationAddress(Map<String, Object> payload) {
        if (payload == null) {
            return;
        }
        Object addrObj = payload.get('address');
        Map<String, Object> rootAddr = (addrObj instanceof Map<String, Object>)
            ? (Map<String, Object>) addrObj
            : new Map<String, Object>();

        Map<String, Object> policyData = (Map<String, Object>) payload.get('policyData');
        if (policyData == null) {
            policyData = new Map<String, Object>();
            payload.put('policyData', policyData);
        }
        Map<String, Object> dwell = (Map<String, Object>) policyData.get('dwell');
        if (dwell == null) {
            dwell = new Map<String, Object>();
            policyData.put('dwell', dwell);
        }
        Map<String, Object> location = (Map<String, Object>) dwell.get('location');
        if (location == null) {
            location = new Map<String, Object>();
            dwell.put('location', location);
        }
        Map<String, Object> existingAddr = (Map<String, Object>) location.get('address');
        Map<String, Object> dwellingAddr = existingAddr != null ? existingAddr : new Map<String, Object>();
        for (String key : FLOOD_DWELL_ADDRESS_KEYS) {
            if (!dwellingAddr.containsKey(key)) {
                Object value = rootAddr.get(key);
                if (value != null) {
                    dwellingAddr.put(key, value);
                }
            }
        }
        if (!dwellingAddr.containsKey('typeCode')) {
            dwellingAddr.put('typeCode', MAILING_ADDRESS_TYPE_CODE);
        }
        location.put('address', dwellingAddr);
    }

    /**
     * Recursively merges two maps. Nested maps are merged; other values are overwritten.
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

    /**
     * Processes form questions (multi-entry like vehicles/drivers).
     */
    private static void processFormQuestion(
        RI_RMQuestionWrapper question,
        Map<String, Object> payload,
        Map<String, Object> existingData
    ) {
        String currentNodeName = QUESTION_PATH_TO_NODE_NAME.get(question.acordPath);
        if (String.isBlank(currentNodeName)) {
            return;
        }

        // Index-matched existing entries. The previous implementation merged every
        // entry against existingList[0], so any key missing from the LWC's payload
        // for vehicle N got back-filled with vehicle 0's value — corrupting the
        // second vehicle's make/model/year/subModel when the dropdowns rendered
        // without selected values (e.g. the choices race on resume).
        List<Object> existingList = null;
        if (existingData != null && existingData.containsKey(currentNodeName)) {
            Object raw = existingData.get(currentNodeName);
            if (raw instanceof List<Object>) {
                existingList = (List<Object>) raw;
            }
        }

        List<Map<String, Object>> allEntries = new List<Map<String, Object>>();
        Integer entryCounter = 1;

        for (Integer i = 0; i < question.formEntries.size(); i++) {
            List<RI_RMQuestionWrapper> formEntry = question.formEntries[i];
            Map<String, Object> temp = new Map<String, Object>();
            for (RI_RMQuestionWrapper subQuestion : formEntry) {
                writeSubQuestionToEntry(subQuestion, temp);
            }

            if (NODE_NAMES_FOR_IDS.contains(currentNodeName)) {
                temp.put('id', String.valueOf(entryCounter));
            }

            // Merge only with this entry's prior record (by index). Preserves
            // server-set fields the LWC doesn't track, without leaking another
            // entry's values.
            if (existingList != null && i < existingList.size() && existingList[i] instanceof Map<String, Object>) {
                Map<String, Object> existingEntry = (Map<String, Object>) existingList[i];
                for (String existingKey : existingEntry.keySet()) {
                    if (!temp.containsKey(existingKey)) {
                        temp.put(existingKey, existingEntry.get(existingKey));
                    }
                }
            }

            allEntries.add(temp);
            entryCounter++;
        }
        payload.put(currentNodeName, allEntries);
    }

    /**
     * Walks a form-entry subQuestion and its followUps tree, writing each answered
     * leaf into the entry map via its acordPath. Without the followUp recursion,
     * answers to nested questions (e.g. SAGEPL1019 = "One Way Mileage" follow-up
     * under SAGEPL0018 = "COMMUTE") never reach policyData.vehicles[i] — they
     * survive only in _formEntryData, then get overwritten with blanks when the
     * LWC re-fetches follow-ups on resume.
     */
    private static void writeSubQuestionToEntry(RI_RMQuestionWrapper subQuestion, Map<String, Object> temp) {
        if (subQuestion == null) {
            return;
        }
        if (subQuestion.acordPath != null) {
            List<String> modAcordPath = new List<String>(subQuestion.acordPath.split('\\.'));
            if (modAcordPath.size() > 1) {
                modAcordPath.remove(0);
            }
            Object subQA = convertAnswerForType(subQuestion.answer, subQuestion.inputType);
            temp.putAll(RI_NodeTraversalHelper.traverseNodePath(modAcordPath, subQA, temp));
        }
        if (subQuestion.followUps != null && !subQuestion.followUps.isEmpty()) {
            for (RI_RMQuestionWrapper fq : subQuestion.followUps) {
                writeSubQuestionToEntry(fq, temp);
            }
        }
    }

    /**
     * Removes agentCredential from each carriers[] entry in-place.
     * Phoenix /validations rejects payloads that include it, but the same body
     * is reused across rating + validations callouts, so we strip on the way to
     * /validations only. Safe to call on a payload with no carriers / empty
     * carriers / no agentCredential — all are no-ops.
     */
    public static void stripAgentCredentials(Map<String, Object> payload) {
        if (payload == null) {
            return;
        }
        Object carriersRaw = payload.get('carriers');
        if (!(carriersRaw instanceof List<Object>)) {
            return;
        }
        for (Object c : (List<Object>) carriersRaw) {
            if (c instanceof Map<String, Object>) {
                ((Map<String, Object>) c).remove('agentCredential');
            }
        }
    }
}

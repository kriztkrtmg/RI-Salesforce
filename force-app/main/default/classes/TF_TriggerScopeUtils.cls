/**
 * @description       : Utility class for filtering the scope of records based on insert or field changes,
 *                      and for validating field population on SObject records.
 * @author            : Ranjan Koirala
 * @group             : Trigger Framework
 * @last modified on  : 07-16-2025
 * @last modified by  : Ranjan Koirala
 **/
public class TF_TriggerScopeUtils {
    /**
     * @description Enum for the field change mode
     */
    public enum FieldChangeMode {
        ANY_CHANGE,
        ALL_CHANGE
    }

    /**
     * @description Filters the list of records based on insert or field changes
     * @param current List of current SObject records (typically Trigger.new)
     * @param historyMap Map of previous SObject records by Id (typically Trigger.oldMap)
     * @param fieldsToCheck List of field API names to detect changes on
     * @param mode FieldChangeMode - ANY_CHANGE or ALL_CHANGE
     * @return Filtered list of records based on specified change mode
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static List<SObject> getScopeRecords(
        List<SObject> current,
        Map<Id, SObject> historyMap,
        List<String> fieldsToCheck,
        FieldChangeMode mode
    ) {
        List<SObject> result = new List<SObject>();

        if (historyMap == null) {
            for (SObject record : current) {
                if (areFieldsPopulated(record, fieldsToCheck)) {
                    result.add(record);
                }
            }
            return result;
        }

        for (SObject record : current) {
            SObject oldRecord = historyMap.get(record.Id);
            if (oldRecord == null) {
                continue;
            }

            Boolean hasChanged = (mode == FieldChangeMode.ANY_CHANGE)
                ? hasAnyFieldChanged(record, oldRecord, fieldsToCheck)
                : haveAllFieldsChanged(record, oldRecord, fieldsToCheck);

            if (hasChanged) {
                result.add(record);
            }
        }
        return result;
    }

    /**
     * @description Checks whether any of the specified fields have changed
     * @param record Current record
     * @param oldRecord Prior version of the record
     * @param fieldsToCheck Field API names to compare
     * @return Boolean indicating if any of the specified fields have changed
     */
    private static Boolean hasAnyFieldChanged(SObject record, SObject oldRecord, List<String> fieldsToCheck) {
        if (!areFieldsPopulated(record, fieldsToCheck)) {
            return false;
        }

        for (String field : fieldsToCheck) {
            Object currentVal = record.get(field);
            Object oldVal = oldRecord.get(field);
            if (!areEqual(currentVal, oldVal)) {
                return true;
            }
        }

        return false;
    }

    /**
     * @description Checks whether all of the specified fields have changed
     * @param record Current record
     * @param oldRecord Prior version of the record
     * @param fieldsToCheck Field API names to compare
     * @return Boolean indicating if all specified fields have changed
     */
    private static Boolean haveAllFieldsChanged(SObject record, SObject oldRecord, List<String> fieldsToCheck) {
        if (!areFieldsPopulated(record, fieldsToCheck)) {
            return false;
        }

        for (String field : fieldsToCheck) {
            Object currentVal = record.get(field);
            Object oldVal = oldRecord.get(field);
            if (areEqual(currentVal, oldVal)) {
                return false;
            }
        }

        return true;
    }

    /**
     * @description Checks if two values are equal
     * @param currentVal Current value
     * @param oldVal Old value
     * @return true if the values are equal; false otherwise
     */
    private static Boolean areEqual(Object currentVal, Object oldVal) {
        return currentVal == oldVal || (currentVal != null && currentVal.equals(oldVal));
    }

    /**
     * @description Checks if all of the specified fields are populated
     * @param record The record to validate
     * @param fieldsToCheck List of field API names to validate
     * @return true if all specified fields are populated; false otherwise
     */
    private static Boolean areFieldsPopulated(SObject record, List<String> fieldsToCheck) {
        for (String field : fieldsToCheck) {
            if (!isFieldPopulated(record, field)) {
                return false;
            }
        }
        return true;
    }

    /**
     * @description Checks if the specified field in an SObject is populated
     * @param record The record to validate
     * @param field The field to validate
     * @return true if the field is populated; false otherwise
     */
    private static Boolean isFieldPopulated(SObject record, String field) {
        return isValuePopulated(record.get(field));
    }

    /**
     * @description Checks if the specified value is populated
     * @param value The value to validate
     * @return true if the value is populated; false otherwise
     */
    private static Boolean isValuePopulated(Object value) {
        return value != null && (!(value instanceof String) || !String.isBlank((String) value));
    }
}

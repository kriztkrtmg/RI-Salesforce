/**
 * @description       : Utility class for filtering the scope of records based on insert or field changes
 * @author            : Ranjan Koirala
 * @group             : Trigger Framework
 * @last modified on  : 07-15-2025
 * @last modified by  : Ranjan Koirala
 **/
public class TF_TriggerScopeUtils {
    /**
     * @description Filters the list of records based on insert or field changes
     * @param current List of current SObject records (typically Trigger.new)
     * @param historyMap Map of previous SObject records by Id (typically Trigger.oldMap)
     * @param fieldsToCheck List of field API names to detect changes on
     * @return Filtered list of records that are either inserted or have changed specified fields
     */
    public static List<SObject> getScopeRecords(
        List<SObject> current,
        Map<Id, SObject> historyMap,
        List<String> fieldsToCheck
    ) {
        List<SObject> result = new List<SObject>();

        if (historyMap == null) {
            return current; // Insert case
        }

        for (SObject record : current) {
            SObject oldRecord = historyMap.get(record.Id);
            if (oldRecord != null && hasAnyFieldChanged(record, oldRecord, fieldsToCheck)) {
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
        for (String field : fieldsToCheck) {
            Object currentVal = record.get(field);
            Object oldVal = oldRecord.get(field);
            if ((currentVal == null && oldVal != null) || (currentVal != null && !currentVal.equals(oldVal))) {
                return true;
            }
        }
        return false;
    }
}

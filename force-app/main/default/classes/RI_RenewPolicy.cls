/**
 * @description Invocable method to renew policies
 * @author Ranjan
 * @date 2025-09-04
 */
public class RI_RenewPolicy {
    /**
     * @description Invocable method to renew policies
     * @param recordIdList List of record IDs
     */
    @InvocableMethod(label='Renew Policies')
    public static void renew(List<RecordIdList> recordIdList) {
        String recordIdString = recordIdList[0].recordId;
        Id recordId = (Id) recordIdString;
        VRNA.customClone.cloneRemarketPolicy(recordId);
    }

    /**
     * @description Record ID list
     */
    public class RecordIdList {
        @InvocableVariable
        public String recordId;
    }
}

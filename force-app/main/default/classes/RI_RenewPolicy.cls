public class RI_RenewPolicy {
	@InvocableMethod(label='Renew Policies')
    public static void renew(List<RecordIdList> recordIdList){
        String recordIdString = recordIdList[0].recordId;
        Id recordId = (Id) recordIdString;
        VRNA.customClone.cloneRemarketPolicy(recordId);
    }

    public class RecordIdList {
        @InvocableVariable
        public String recordId;
    }
}
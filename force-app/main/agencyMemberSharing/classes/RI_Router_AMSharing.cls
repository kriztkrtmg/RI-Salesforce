public with sharing class RI_Router_AMSharing {

    @InvocableMethod(label='Execute Sharing Batches')
    public static void invokeSharingBatch(List<InputVariables> inputVariables){
            String recordIdString = inputVariables[0].recordId;
            System.Debug(recordIdString);
            Id recordId = (Id) recordIdString;
            // Invoke the batch classes
            invokeAccountBatch(recordId);
            invokePolicyBatch(recordId);
            invokeIBLFBatch(recordId);
            invokePartnerBatch(recordId);
        }
    
    
    public static void invokeAccountBatch(Id recordId){
        RI_Account_AMSharing batchInstance = new RI_Account_AMSharing(recordId);
        Database.executeBatch(batchInstance);
    }
    
    public static void invokePolicyBatch(Id recordId){
        RI_Policy_AMSharing batchInstance = new RI_Policy_AMSharing(recordId);
        Database.executeBatch(batchInstance);
    }
    
    public static void invokeIBLFBatch(Id recordId){
        RI_IBLF_AMSharing batchInstance = new RI_IBLF_AMSharing(recordId);
        Database.executeBatch(batchInstance);
    }
    
    public static void invokePartnerBatch(Id recordId){
        RI_Partner_AMSharing batchInstance = new RI_Partner_AMSharing(recordId);
        Database.executeBatch(batchInstance);
    }
    
    public class InputVariables {
        @InvocableVariable
        public String recordId;
    }
}
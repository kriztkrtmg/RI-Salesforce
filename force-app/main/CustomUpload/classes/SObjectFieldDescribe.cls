public class SObjectFieldDescribe {
    @AuraEnabled public String label;
    @AuraEnabled public String apiName;
    
    public SObjectFieldDescribe(String label, String apiName) {
        this.label = label;
        this.apiName = apiName;
    }
} 
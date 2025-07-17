public class SObjectDescribe {
    @AuraEnabled public String label;
    @AuraEnabled public String apiName;
    
    public SObjectDescribe(String label, String apiName) {
        this.label = label;
        this.apiName = apiName;
    }
} 
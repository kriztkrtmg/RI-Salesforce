public with sharing class RI_AgencyMemberHelper {
    
    public static void calculateSharesForMembers(List<Agency_Member__c> history, List<Agency_Member__c> current){
        List<User_Sharing_Job__c> jobs = new List<User_Sharing_Job__c>();
        for(Agency_Member__c am : current){
            if(am.Agency__r.Agency_Type__c == RETAIL_TYPE){
                retailMembers.add(am);
                shareType = 'Retail';
            }else if (am.Agency__r.Agency_Type__c == HIVE_TYPE || am.Agency__r.Agency_Type__c == PLATFORM_TYPE){
                hivePlatformMembers.add(am);
                shareType = 'Hive/Platform';
            }
            jobs.add(new User_Sharing_Job__c(User_Id__c = am.User__c, Sharing_Type__c = shareType, Status__c = 'New'));
        }
        if(!jobs.isEmpty() && !Test.isRunningTest()){
            insert jobs;
        }
    }
}
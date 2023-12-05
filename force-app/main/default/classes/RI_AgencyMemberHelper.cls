public with sharing class RI_AgencyMemberHelper {
    static final String RETAIL_TYPE = 'Retail';
    static final String HIVE_TYPE = 'Hive';
    static final String PLATFORM_TYPE = 'Platform';
    
    public static void calculateSharesForMembers(List<Agency_Member__c> history, List<Agency_Member__c> current){
        List<Id> amIds = new List<Id>();
        for(Agency_Member__c am : current){
            amIds.add(am.Id);
        }
        List<Agency_Member__c> fullMemberObjects = new RI_AgencyMemberSelector()
                                                        .getMembersByUserIds(amIds)
                                                        .queryData();
        List<User_Sharing_Job__c> jobs = new List<User_Sharing_Job__c>();
        for(Agency_Member__c am : fullMemberObjects){
            String shareType = 'Retail'; //Default
           if (am.Agency__r.Agency_Type__c == HIVE_TYPE || am.Agency__r.Agency_Type__c == PLATFORM_TYPE){
                shareType = 'Hive/Platform';
            }
            jobs.add(new User_Sharing_Job__c(User_Id__c = am.User__c, Sharing_Type__c = shareType, Status__c = 'New'));
        }
        if(!jobs.isEmpty() && !Test.isRunningTest()){
            insert jobs;
        }
    }
}
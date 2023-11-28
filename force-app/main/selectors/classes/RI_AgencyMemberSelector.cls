@SuppressWarnings( 'PMD.ApexSOQLInjection')
public with sharing class RI_AgencyMemberSelector {
    @TestVisible
    List<Agency_Member__c> mockedData;
    String query = '';
    Set<String> fieldList = new Set<String>{
        'Id',
        'CreatedDate',
        'User__c',
        'Agency_Member_Role__c',
        'Employee_record_Account__c',
        'Primary_Producer__c',
        'Agency__c'
    };

    public RI_AgencyMemberSelector addField(String singleField){
        this.fieldList.add(singleField);
        return this;
    }

    public RI_AgencyMemberSelector addFields(List<String> moreFields){
        this.fieldList.addAll(moreFields);
        return this;
    }
    
    public RI_AgencyMemberSelector getSchedulesForPolicy(Id policyId){
        this.query = 'SELECT ' + String.join(fieldList, ',') + ' FROM Agency_Member__c WHERE VRNA__Policy__c = \'' + policyId + '\'' ;
        return this;
    }

    public List<Agency_Member__c> queryData(){
        if(Test.isRunningTest() && mockedData != null){
            return mockedData;
        }
        return Database.query(this.query);
    }
}
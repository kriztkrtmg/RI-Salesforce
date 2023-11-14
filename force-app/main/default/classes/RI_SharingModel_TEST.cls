@isTest
public without sharing class RI_SharingModel_TEST {
    static final Id BUSINESS_ACCOUNT_RECORD_TYPE_ID = Schema.SObjectType.Account
        .getRecordTypeInfosByDeveloperName().get('Business_Account').getRecordTypeId();

    static User manager1,
                subAgent1,
                manager2,
                subAgent2;

    @isTest
    static void createLeadShares(){
        String agency1 = RI_TestUtility.getFakeId(Account.SObjectType);
        String agency2 = RI_TestUtility.getFakeId(Account.SObjectType);

        manager1 = RI_TestUtility.createUser('FN_TEST_1', 'LN_TEST_1', UserInfo.getProfileId());
        manager1.Agency_Id__c = agency1;
        manager1.Id = null;
        subAgent1 = RI_TestUtility.createUser('Agent1_FN', 'Agent1_LN', UserInfo.getProfileId());
        subAgent1.Agency_Id__c = agency1;
        subAgent1.Id = null;

        manager2 = RI_TestUtility.createUser('FN_TEST_2', 'LN_TEST_2', UserInfo.getProfileId());
        manager2.Agency_Id__c = agency2;
        manager2.Id = null;
        subAgent2 = RI_TestUtility.createUser('Agent2_FN', 'Agent2_LN', UserInfo.getProfileId());
        subAgent2.Agency_Id__c = agency2;
        subAgent2.Id = null;

        insert new List<User>{ manager1, manager2, subAgent1, subAgent2 };
        //Create Leads
        Lead agencyALead = RI_TestUtility.createLead('FN_LEAD_1', 'LN_LEAD_1');
        agencyALead.ownerId = subAgent1.Id;
        Lead agencyBLead = RI_TestUtility.createLead('FN_LEAD_2', 'LN_LEAD_2');
        agencyBLead.ownerId = manager2.Id;

        List<Lead> leadData = new List<Lead>{ agencyALead, agencyBLead };
        List<LeadShare> leadShares;
        Test.startTest();
        {
            leadShares = RI_SharingModel.buildAgencyShares(leadData, Lead.OwnerId, new RI_SharingModel.LeadShareBuilder());
        }
        Test.stopTest();
        system.assertEquals(2, leadShares.size(), 'There should be 2 lead shares created.');
    }

    @isTest
    static void filterSObjectList(){
        String agency1 = RI_TestUtility.getFakeId(Account.SObjectType);
        String agency2 = RI_TestUtility.getFakeId(Account.SObjectType);

        manager1 = RI_TestUtility.createUser('FN_TEST_1', 'LN_TEST_1', UserInfo.getProfileId());
        manager1.Agency_Id__c = agency1;
        manager1.Id = null;
        subAgent1 = RI_TestUtility.createUser('Agent1_FN', 'Agent1_LN', UserInfo.getProfileId());
        subAgent1.Agency_Id__c = agency1;
        subAgent1.Id = null;

        manager2 = RI_TestUtility.createUser('FN_TEST_2', 'LN_TEST_2', UserInfo.getProfileId());
        manager2.Agency_Id__c = agency2;
        manager2.Id = null;
        subAgent2 = RI_TestUtility.createUser('Agent2_FN', 'Agent2_LN', UserInfo.getProfileId());
        subAgent2.Agency_Id__c = agency2;
        subAgent2.Id = null;

        insert new List<User>{ manager1, manager2, subAgent1, subAgent2 };

        Account account1 = RI_TestUtility.createAccount(BUSINESS_ACCOUNT_RECORD_TYPE_ID);
        account1.ownerId = manager1.Id;
        Account account2 = RI_TestUtility.createAccount(BUSINESS_ACCOUNT_RECORD_TYPE_ID);
        account2.ownerId = manager2.Id;
        Map<Id, Account> oldMap = new Map<Id, Account>{
            account1.Id => account1.clone(),
            account2.Id => account2.clone()
        };
        account1.ownerId = manager2.Id; //Change agency
        account2.ownerId = subAgent2.Id; //Change owner but stay in agency
        List<Account> updatedList = new List<Account>{ account1, account2 };
        List<SObject> filteredList;
        Test.startTest();
        {
            filteredList = RI_SharingModel.filterByNewAgency(updatedList, oldMap, Account.OwnerId);
        }
        Test.stopTest();
        system.assertEquals(1, filteredList.size(), 'The filter should only return 1 record');
        system.assertEquals(manager2.Id, filteredList[0].get('OwnerId'), 'The account moving to a new agency should be returned.');
    }
}
@SuppressWarnings( 'PMD.ApexUnitTestClassShouldHaveAsserts' )
@isTest
public without sharing class RI_AgencyTriggerHandler_TEST {
 
    /*@isTest
    static void moveAgencyToInactive(){

        //Agency
        Agency__c agency1 = RI_TestUtility.createAgency('Agency 1');
        agency1.Id = null;
        insert agency1;

        //Users
        User producer1 = RI_TestUtility.createUser('FN_TEST_1', 'LN_TEST_1', UserInfo.getProfileId());
        producer1.Id = null;
        User producer2 = RI_TestUtility.createUser('FN_TEST_2', 'LN_TEST_2', UserInfo.getProfileId());
        producer2.Id = null;
        insert new List<User>{ producer1, producer2 };

        //Agency Members
        Agency_Member__c mem1 = RI_TestUtility.createAgencyMember(agency1.Id, producer1.Id);
        mem1.Id = null;
        Agency_Member__c mem2 = RI_TestUtility.createAgencyMember(agency1.Id, producer2.Id);
        mem2.Id = null;
        insert new List<Agency_Member__c>{ mem1, mem2 };

        //Accounts
        Account acc1 = RI_TestUtility.createAccount('Acc1');
        acc1.OwnerId = producer1.Id;
        Account acc2 = RI_TestUtility.createAccount('Acc2');
        acc2.OwnerId = producer1.Id;
        List<Account> accountData = new List<Account>{ acc1, acc2 };
        insert accountData;
        insert RI_SharingModel.buildRetailShares(accountData, Account.OwnerId, new RI_SharingModel.AccountShareBuilder());

        Test.startTest();
        {
            agency1.Agency_Status__c = RI_AgencyHelper.CLOSED_STATUS;
            update agency1;
        }
        Test.stopTest();
    }*/
}
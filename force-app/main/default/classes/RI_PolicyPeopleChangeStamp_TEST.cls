@IsTest
private class RI_PolicyPeopleChangeStamp_TEST {
    @IsTest
    static void nullAndEmptyInputsAreSafe() {
        Test.startTest();
        RI_PolicyPeopleChangeStamp.stampChangeDates(null, null);
        RI_PolicyPeopleChangeStamp.stampChangeDates(new List<VRNA__Policy__c>(), new Map<Id, VRNA__Policy__c>());
        Test.stopTest();
    }

    @IsTest
    static void noChangesDoNotStampDates() {
        Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        Id userId = UserInfo.getUserId();

        VRNA__Policy__c oldPolicy = new VRNA__Policy__c(
            Id = fakeId,
            VRNA__Primary_Producer__c = userId,
            Customer_Service_Representative__c = userId,
            VRNA__Account_Manager__c = userId
        );
        VRNA__Policy__c newPolicy = new VRNA__Policy__c(
            Id = fakeId,
            VRNA__Primary_Producer__c = userId,
            Customer_Service_Representative__c = userId,
            VRNA__Account_Manager__c = userId
        );

        Test.startTest();
        RI_PolicyPeopleChangeStamp.stampChangeDates(
            new List<VRNA__Policy__c>{ newPolicy },
            new Map<Id, VRNA__Policy__c>{ fakeId => oldPolicy }
        );
        Test.stopTest();

        System.assertEquals(null, newPolicy.Producer_Changed_Date__c, 'No producer change — date must stay null');
        System.assertEquals(null, newPolicy.CSR_Changed_Date__c, 'No CSR change — date must stay null');
        System.assertEquals(null, newPolicy.Account_Manager_Changed_Date__c, 'No AM change — date must stay null');
    }

    @IsTest
    static void producerChangeSetsDate() {
        Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        Id oldUserId = UserInfo.getUserId();
        Id newUserId = RI_TestUtility.getFakeId(User.SObjectType);

        VRNA__Policy__c oldPolicy = new VRNA__Policy__c(Id = fakeId, VRNA__Primary_Producer__c = oldUserId);
        VRNA__Policy__c newPolicy = new VRNA__Policy__c(Id = fakeId, VRNA__Primary_Producer__c = newUserId);

        Test.startTest();
        RI_PolicyPeopleChangeStamp.stampChangeDates(
            new List<VRNA__Policy__c>{ newPolicy },
            new Map<Id, VRNA__Policy__c>{ fakeId => oldPolicy }
        );
        Test.stopTest();

        System.assertEquals(Date.today(), newPolicy.Producer_Changed_Date__c, 'Producer changed — date must be today');
        System.assertEquals(null, newPolicy.CSR_Changed_Date__c, 'CSR unchanged — date must stay null');
    }

    @IsTest
    static void csrChangeSetsDate() {
        Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        Id oldUserId = UserInfo.getUserId();
        Id newUserId = RI_TestUtility.getFakeId(User.SObjectType);

        VRNA__Policy__c oldPolicy = new VRNA__Policy__c(Id = fakeId, Customer_Service_Representative__c = oldUserId);
        VRNA__Policy__c newPolicy = new VRNA__Policy__c(Id = fakeId, Customer_Service_Representative__c = newUserId);

        Test.startTest();
        RI_PolicyPeopleChangeStamp.stampChangeDates(
            new List<VRNA__Policy__c>{ newPolicy },
            new Map<Id, VRNA__Policy__c>{ fakeId => oldPolicy }
        );
        Test.stopTest();

        System.assertEquals(Date.today(), newPolicy.CSR_Changed_Date__c, 'CSR changed — date must be today');
        System.assertEquals(null, newPolicy.Producer_Changed_Date__c, 'Producer unchanged — date must stay null');
    }

    @IsTest
    static void accountManagerChangeSetsDate() {
        Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        Id oldUserId = UserInfo.getUserId();
        Id newUserId = RI_TestUtility.getFakeId(User.SObjectType);

        VRNA__Policy__c oldPolicy = new VRNA__Policy__c(Id = fakeId, VRNA__Account_Manager__c = oldUserId);
        VRNA__Policy__c newPolicy = new VRNA__Policy__c(Id = fakeId, VRNA__Account_Manager__c = newUserId);

        Test.startTest();
        RI_PolicyPeopleChangeStamp.stampChangeDates(
            new List<VRNA__Policy__c>{ newPolicy },
            new Map<Id, VRNA__Policy__c>{ fakeId => oldPolicy }
        );
        Test.stopTest();

        System.assertEquals(Date.today(), newPolicy.Account_Manager_Changed_Date__c, 'AM changed — date must be today');
        System.assertEquals(null, newPolicy.Producer_Changed_Date__c, 'Producer unchanged — date must stay null');
    }

    @IsTest
    static void missingOldRecordIsSkipped() {
        Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);
        VRNA__Policy__c newPolicy = new VRNA__Policy__c(Id = fakeId, VRNA__Primary_Producer__c = UserInfo.getUserId());

        Test.startTest();
        RI_PolicyPeopleChangeStamp.stampChangeDates(
            new List<VRNA__Policy__c>{ newPolicy },
            new Map<Id, VRNA__Policy__c>()
        );
        Test.stopTest();

        System.assertEquals(null, newPolicy.Producer_Changed_Date__c, 'No old record — nothing stamped');
    }
}

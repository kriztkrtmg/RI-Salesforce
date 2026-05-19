/**
 * @description Tests for TF_PolicyFieldUpdateService.enforceOwnerFromPrimaryProducer.
 *              Covers insert, update, null-producer, and house-policy scenarios.
 */
@IsTest
private class TF_PolicyFieldUpdateService_TEST {
    private static User testUser = RI_TestUtility.createAdminUser();

    /**
     * @description On insert, Owner snaps to Primary Producer when Primary Producer is populated.
     */
    @IsTest
    static void testEnforceOwnerFromPrimaryProducer_OnInsert() {
        System.runAs(testUser) {
            User producer = RI_TestUtility.createUser('Pol', 'Producer', testUser.ProfileId);

            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.OwnerId = testUser.Id;
            policy.VRNA__Primary_Producer__c = producer.Id;

            Test.startTest();
            TF_PolicyFieldUpdateService.enforceOwnerFromPrimaryProducer(
                new List<VRNA__Policy__c>{ policy },
                null
            );
            Test.stopTest();

            System.assertEquals(producer.Id, policy.OwnerId, 'Owner should snap to Primary Producer on insert');
        }
    }

    /**
     * @description House policies use Account Manager as the Owner — Primary Producer is
     * irrelevant when House = true.
     */
    @IsTest
    static void testEnforceOwnerFromPrimaryProducer_HousePolicyUsesAM() {
        System.runAs(testUser) {
            User accountMgr = RI_TestUtility.createUser('House', 'AM', testUser.ProfileId);
            User producer = RI_TestUtility.createUser('House', 'Producer', testUser.ProfileId);

            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.OwnerId = testUser.Id;
            policy.VRNA__House__c = true;
            policy.VRNA__Account_Manager__c = accountMgr.Id;
            // PP is set but should be ignored because this is a House policy
            policy.VRNA__Primary_Producer__c = producer.Id;

            Test.startTest();
            TF_PolicyFieldUpdateService.enforceOwnerFromPrimaryProducer(
                new List<VRNA__Policy__c>{ policy },
                null
            );
            Test.stopTest();

            System.assertEquals(
                accountMgr.Id,
                policy.OwnerId,
                'House policy owner should snap to Account Manager'
            );
        }
    }

    /**
     * @description House policy with no Account Manager leaves Owner alone (we don't fall
     * back to Primary Producer when House = true).
     */
    @IsTest
    static void testEnforceOwnerFromPrimaryProducer_HousePolicyNoAMLeavesOwner() {
        System.runAs(testUser) {
            User producer = RI_TestUtility.createUser('House', 'NoAM', testUser.ProfileId);

            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.OwnerId = testUser.Id;
            policy.VRNA__House__c = true;
            policy.VRNA__Account_Manager__c = null;
            policy.VRNA__Primary_Producer__c = producer.Id;

            Test.startTest();
            TF_PolicyFieldUpdateService.enforceOwnerFromPrimaryProducer(
                new List<VRNA__Policy__c>{ policy },
                null
            );
            Test.stopTest();

            System.assertEquals(
                testUser.Id,
                policy.OwnerId,
                'House policy with null Account Manager should leave Owner alone'
            );
        }
    }

    /**
     * @description Toggling House from false → true on update re-routes Owner from PP to AM.
     */
    @IsTest
    static void testEnforceOwnerFromPrimaryProducer_HouseToggleFlipsToAM() {
        System.runAs(testUser) {
            User accountMgr = RI_TestUtility.createUser('Toggle', 'AM', testUser.ProfileId);
            User producer = RI_TestUtility.createUser('Toggle', 'Producer', testUser.ProfileId);

            Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.Id = fakeId;
            policy.OwnerId = producer.Id;
            policy.VRNA__House__c = true;
            policy.VRNA__Account_Manager__c = accountMgr.Id;
            policy.VRNA__Primary_Producer__c = producer.Id;

            VRNA__Policy__c oldPolicy = new VRNA__Policy__c();
            oldPolicy.Id = fakeId;
            oldPolicy.OwnerId = producer.Id;
            oldPolicy.VRNA__House__c = false;
            oldPolicy.VRNA__Account_Manager__c = accountMgr.Id;
            oldPolicy.VRNA__Primary_Producer__c = producer.Id;

            Map<Id, SObject> historyMap = new Map<Id, SObject>{ fakeId => oldPolicy };

            Test.startTest();
            TF_PolicyFieldUpdateService.enforceOwnerFromPrimaryProducer(
                new List<VRNA__Policy__c>{ policy },
                historyMap
            );
            Test.stopTest();

            System.assertEquals(
                accountMgr.Id,
                policy.OwnerId,
                'Toggling House to true should switch Owner to Account Manager'
            );
        }
    }

    /**
     * @description When Primary Producer is null, Owner is left untouched (preserves the
     * Unclaimed Account / pre-claim lifecycle).
     */
    @IsTest
    static void testEnforceOwnerFromPrimaryProducer_NullProducerLeavesOwner() {
        System.runAs(testUser) {
            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.OwnerId = testUser.Id;
            policy.VRNA__Primary_Producer__c = null;

            Test.startTest();
            TF_PolicyFieldUpdateService.enforceOwnerFromPrimaryProducer(
                new List<VRNA__Policy__c>{ policy },
                null
            );
            Test.stopTest();

            System.assertEquals(testUser.Id, policy.OwnerId, 'Owner stays put when Primary Producer is null');
        }
    }

    /**
     * @description On update, Owner re-snaps when Primary Producer changes.
     */
    @IsTest
    static void testEnforceOwnerFromPrimaryProducer_PrimaryProducerChange() {
        System.runAs(testUser) {
            User newProducer = RI_TestUtility.createUser('NewPol', 'Producer', testUser.ProfileId);

            Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.Id = fakeId;
            policy.OwnerId = testUser.Id;
            policy.VRNA__Primary_Producer__c = newProducer.Id;

            VRNA__Policy__c oldPolicy = new VRNA__Policy__c();
            oldPolicy.Id = fakeId;
            oldPolicy.OwnerId = testUser.Id;
            oldPolicy.VRNA__Primary_Producer__c = testUser.Id;

            Map<Id, SObject> historyMap = new Map<Id, SObject>{ fakeId => oldPolicy };

            Test.startTest();
            TF_PolicyFieldUpdateService.enforceOwnerFromPrimaryProducer(
                new List<VRNA__Policy__c>{ policy },
                historyMap
            );
            Test.stopTest();

            System.assertEquals(
                newProducer.Id,
                policy.OwnerId,
                'Owner should snap to new Primary Producer on update'
            );
        }
    }

    /**
     * @description On update, AM-only changes still re-affirm Owner = Primary Producer.
     */
    @IsTest
    static void testEnforceOwnerFromPrimaryProducer_AccountManagerChangeReaffirms() {
        System.runAs(testUser) {
            User newAm = RI_TestUtility.createUser('PolAM', 'New', testUser.ProfileId);

            Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.Id = fakeId;
            policy.OwnerId = testUser.Id; // out of sync with PP
            policy.VRNA__Primary_Producer__c = testUser.Id;
            policy.VRNA__Account_Manager__c = newAm.Id;

            VRNA__Policy__c oldPolicy = new VRNA__Policy__c();
            oldPolicy.Id = fakeId;
            oldPolicy.OwnerId = testUser.Id;
            oldPolicy.VRNA__Primary_Producer__c = testUser.Id;
            oldPolicy.VRNA__Account_Manager__c = null;

            Map<Id, SObject> historyMap = new Map<Id, SObject>{ fakeId => oldPolicy };

            Test.startTest();
            TF_PolicyFieldUpdateService.enforceOwnerFromPrimaryProducer(
                new List<VRNA__Policy__c>{ policy },
                historyMap
            );
            Test.stopTest();

            System.assertEquals(
                testUser.Id,
                policy.OwnerId,
                'Owner is re-affirmed to Primary Producer when Account Manager changes'
            );
        }
    }

    /**
     * @description When neither Primary Producer nor Account Manager changes, Owner is not touched.
     */
    @IsTest
    static void testEnforceOwnerFromPrimaryProducer_NoRelevantChange() {
        System.runAs(testUser) {
            User producer = RI_TestUtility.createUser('Stable', 'Producer', testUser.ProfileId);

            Id fakeId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.Id = fakeId;
            policy.OwnerId = testUser.Id;
            policy.VRNA__Primary_Producer__c = producer.Id;

            VRNA__Policy__c oldPolicy = new VRNA__Policy__c();
            oldPolicy.Id = fakeId;
            oldPolicy.OwnerId = testUser.Id;
            oldPolicy.VRNA__Primary_Producer__c = producer.Id;

            Map<Id, SObject> historyMap = new Map<Id, SObject>{ fakeId => oldPolicy };

            Test.startTest();
            TF_PolicyFieldUpdateService.enforceOwnerFromPrimaryProducer(
                new List<VRNA__Policy__c>{ policy },
                historyMap
            );
            Test.stopTest();

            System.assertEquals(
                testUser.Id,
                policy.OwnerId,
                'Owner is untouched when PP and AM are unchanged'
            );
        }
    }
}

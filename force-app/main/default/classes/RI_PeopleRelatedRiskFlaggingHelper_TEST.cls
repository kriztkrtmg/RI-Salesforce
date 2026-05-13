@IsTest
private class RI_PeopleRelatedRiskFlaggingHelper_TEST {
    // ── scope guards ────────────────────────────────────────────────────────

    @IsTest
    static void nullScope_returnsMapUntouched() {
        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            null,
            new Map<Id, VRNA__Policy__c>()
        );
        System.assertEquals(0, result.size(), 'Null scope should return map unchanged');
    }

    @IsTest
    static void emptyScope_returnsMapUntouched() {
        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>(),
            new Map<Id, VRNA__Policy__c>()
        );
        System.assertEquals(0, result.size(), 'Empty scope should return map unchanged');
    }

    // ── no changes ──────────────────────────────────────────────────────────

    @IsTest
    static void policyWithNoChanges_notAddedToUpdateMap() {
        VRNA__Policy__c policy = new VRNA__Policy__c();

        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );

        System.assertEquals(0, result.size(), 'Policy with no risk changes should not be queued for update');
    }

    // ── Inactive_Producer ───────────────────────────────────────────────────

    @IsTest
    static void activeProducer_doesNotSetInactiveFlag() {
        // Running user is always active — use it as the producer
        VRNA__Policy__c policy = new VRNA__Policy__c(VRNA__Primary_Producer__c = UserInfo.getUserId());

        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );

        VRNA__Policy__c updated = result.get(policy.Id);
        Boolean flagSet =
            updated != null &&
            String.isNotBlank(updated.People_Related_Risk__c) &&
            updated.People_Related_Risk__c.contains('Inactive_Producer');
        System.assert(!flagSet, 'Active producer should not set Inactive_Producer flag');
    }

    @IsTest
    static void inactiveProducer_setsInactiveFlag() {
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;
        User inactiveProducer = RI_TestUtility.createUser('Inactive', 'Producer', profileId);
        inactiveProducer.Username = 'inactive.producer.people.risk@example.com.test';
        inactiveProducer.Email = 'inactive.producer.people.risk@example.com';
        inactiveProducer.VRNA__Producer__c = true;
        inactiveProducer.IsActive = false;
        inactiveProducer.Id = null;
        insert inactiveProducer;

        VRNA__Policy__c policy = new VRNA__Policy__c(VRNA__Primary_Producer__c = inactiveProducer.Id);

        Test.startTest();
        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );
        Test.stopTest();

        VRNA__Policy__c updated = result.get(policy.Id);
        System.assertNotEquals(null, updated, 'Policy with inactive producer should be queued for update');
        System.assert(
            updated.People_Related_Risk__c.contains('Inactive_Producer'),
            'Inactive_Producer flag should be set when producer is inactive'
        );
    }

    @IsTest
    static void inactiveProducerFlagCleared_whenProducerBecomesActive() {
        // Existing flag but running user (always active) is now the producer
        VRNA__Policy__c policy = new VRNA__Policy__c(
            People_Related_Risk__c = 'Inactive_Producer',
            VRNA__Primary_Producer__c = UserInfo.getUserId()
        );

        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );

        VRNA__Policy__c updated = result.get(policy.Id);
        System.assertNotEquals(null, updated, 'Policy should be queued to clear stale flag');
        System.assert(
            !updated.People_Related_Risk__c.contains('Inactive_Producer'),
            'Inactive_Producer flag should be cleared when producer is active'
        );
    }

    // ── Recent_Change_in_Producer ───────────────────────────────────────────

    @IsTest
    static void recentProducerChange_setsFlag() {
        VRNA__Policy__c policy = new VRNA__Policy__c(Producer_Changed_Date__c = Date.today().addDays(-10));

        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );

        VRNA__Policy__c updated = result.get(policy.Id);
        System.assertNotEquals(null, updated, 'Policy should be queued for update');
        System.assert(
            updated.People_Related_Risk__c.contains('Recent_Change_in_Producer'),
            'Recent_Change_in_Producer should be set when change is within 180 days'
        );
    }

    @IsTest
    static void oldProducerChange_doesNotSetFlag() {
        VRNA__Policy__c policy = new VRNA__Policy__c(Producer_Changed_Date__c = Date.today().addDays(-200));

        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );

        VRNA__Policy__c updated = result.get(policy.Id);
        Boolean flagSet =
            updated != null &&
            String.isNotBlank(updated.People_Related_Risk__c) &&
            updated.People_Related_Risk__c.contains('Recent_Change_in_Producer');
        System.assert(!flagSet, 'Recent_Change_in_Producer should not be set for change older than 180 days');
    }

    @IsTest
    static void producerChangeFlagCleared_whenDateExpired() {
        VRNA__Policy__c policy = new VRNA__Policy__c(
            People_Related_Risk__c = 'Recent_Change_in_Producer',
            Producer_Changed_Date__c = Date.today().addDays(-200)
        );

        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );

        VRNA__Policy__c updated = result.get(policy.Id);
        System.assertNotEquals(null, updated, 'Policy should be queued to clear stale flag');
        System.assert(
            !updated.People_Related_Risk__c.contains('Recent_Change_in_Producer'),
            'Recent_Change_in_Producer should be cleared when change is older than 180 days'
        );
    }

    // ── Recent_Change_in_Service_Staff ──────────────────────────────────────

    @IsTest
    static void recentCsrChange_setsServiceStaffFlag() {
        VRNA__Policy__c policy = new VRNA__Policy__c(CSR_Changed_Date__c = Date.today().addDays(-30));

        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );

        VRNA__Policy__c updated = result.get(policy.Id);
        System.assertNotEquals(null, updated, 'Policy should be queued for update');
        System.assert(
            updated.People_Related_Risk__c.contains('Recent_Change_in_Service_Staff'),
            'Recent_Change_in_Service_Staff should be set when CSR changed within 180 days'
        );
    }

    @IsTest
    static void recentAmChange_setsServiceStaffFlag() {
        VRNA__Policy__c policy = new VRNA__Policy__c(Account_Manager_Changed_Date__c = Date.today().addDays(-30));

        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );

        VRNA__Policy__c updated = result.get(policy.Id);
        System.assertNotEquals(null, updated, 'Policy should be queued for update');
        System.assert(
            updated.People_Related_Risk__c.contains('Recent_Change_in_Service_Staff'),
            'Recent_Change_in_Service_Staff should be set when AM changed within 180 days'
        );
    }

    @IsTest
    static void bothServiceStaffChangesRecent_setsFlag() {
        VRNA__Policy__c policy = new VRNA__Policy__c(
            CSR_Changed_Date__c = Date.today().addDays(-30),
            Account_Manager_Changed_Date__c = Date.today().addDays(-15)
        );

        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );

        VRNA__Policy__c updated = result.get(policy.Id);
        System.assertNotEquals(null, updated, 'Policy should be queued for update');
        System.assert(
            updated.People_Related_Risk__c.contains('Recent_Change_in_Service_Staff'),
            'Recent_Change_in_Service_Staff should be set when both CSR and AM changed recently'
        );
    }

    @IsTest
    static void oldServiceStaffChanges_clearsFlagWhenExisting() {
        VRNA__Policy__c policy = new VRNA__Policy__c(
            People_Related_Risk__c = 'Recent_Change_in_Service_Staff',
            CSR_Changed_Date__c = Date.today().addDays(-200),
            Account_Manager_Changed_Date__c = Date.today().addDays(-200)
        );

        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );

        VRNA__Policy__c updated = result.get(policy.Id);
        System.assertNotEquals(null, updated, 'Policy should be queued to clear stale flag');
        System.assert(
            !updated.People_Related_Risk__c.contains('Recent_Change_in_Service_Staff'),
            'Recent_Change_in_Service_Staff should be cleared when both change dates exceed 180 days'
        );
    }

    @IsTest
    static void nullServiceStaffDates_noServiceStaffFlag() {
        VRNA__Policy__c policy = new VRNA__Policy__c(
            CSR_Changed_Date__c = null,
            Account_Manager_Changed_Date__c = null
        );

        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );

        VRNA__Policy__c updated = result.get(policy.Id);
        Boolean flagSet =
            updated != null &&
            String.isNotBlank(updated.People_Related_Risk__c) &&
            updated.People_Related_Risk__c.contains('Recent_Change_in_Service_Staff');
        System.assert(!flagSet, 'Recent_Change_in_Service_Staff should not be set when dates are null');
    }

    // ── existing flags preservation ──────────────────────────────────────────

    @IsTest
    static void existingUnrelatedFlags_preserved() {
        // An unrelated flag already on the policy should survive
        VRNA__Policy__c policy = new VRNA__Policy__c(
            People_Related_Risk__c = 'Some_Other_Flag',
            Producer_Changed_Date__c = Date.today().addDays(-10)
        );

        Map<Id, VRNA__Policy__c> result = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(
            new List<VRNA__Policy__c>{ policy },
            new Map<Id, VRNA__Policy__c>()
        );

        VRNA__Policy__c updated = result.get(policy.Id);
        System.assertNotEquals(null, updated, 'Policy should be queued for update');
        System.assert(
            updated.People_Related_Risk__c.contains('Some_Other_Flag'),
            'Pre-existing unrelated flags should be preserved'
        );
        System.assert(
            updated.People_Related_Risk__c.contains('Recent_Change_in_Producer'),
            'New flag should also be present'
        );
    }
}

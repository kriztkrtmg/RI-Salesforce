/**
 * @description Test class for RI_CommAutomationTargetFilter
 */
@IsTest
private class RI_CommAutomationTargetFilter_TEST {
    @TestSetup
    static void setupData() {
        // Ensure there is at least one admin user available for runAs
        RI_TestUtility.createAdminUser();
    }

    @IsTest
    static void testApplyTargetFiltersWithAgenciesAndProducersPolicy() {
        User adminUser = [
            SELECT Id
            FROM User
            WHERE Username = 'unitTestUser@renegadeinsurance.com'
            LIMIT 1
        ];

        // Agency targeting now resolves Ids → Names against Agency__c, because the underlying
        // Policy.VRNA__Branch__c is a picklist of agency names (not a lookup). Seed real Agency__c
        // rows so the filter actually builds a non-empty IN clause.
        Agency__c agencyOne = new Agency__c(Agency_Type__c = 'Platform', Agency_Status__c = 'Active');
        Agency__c agencyTwo = new Agency__c(Agency_Type__c = 'Platform', Agency_Status__c = 'Active');
        insert new List<Agency__c>{ agencyOne, agencyTwo };

        System.runAs(adminUser) {
            Communication_Automation__c automation = new Communication_Automation__c(
                Target_Object__c = 'VRNA__Policy__c',
                Target_Agencies__c = String.valueOf(agencyOne.Id) + ',' + String.valueOf(agencyTwo.Id),
                Target_Producers__c = '005000000000AAA,005000000000BBB',
                OwnerId = adminUser.Id
            );

            String baseWhere = 'VRNA__Status__c = \'New\'';

            Test.startTest();
            String result = RI_CommAutomationTargetFilter.applyTargetFilters(baseWhere, automation);
            Test.stopTest();

            System.assert(result.contains('VRNA__Status__c = \'New\''), 'Base where clause should be preserved');
            System.assert(result.contains('VRNA__Branch__c IN'), 'Agency filter should be applied for VRNA__Policy__c');
            System.assert(
                result.contains('VRNA__Primary_Producer__c IN'),
                'Producer filter should be applied for VRNA__Policy__c'
            );
        }
    }

    @IsTest
    static void testApplyTargetFiltersDefaultsToOwnerWhenNoTargetsAccount() {
        Profile standardProfile = [
            SELECT Id
            FROM Profile
            WHERE Name = 'Standard User'
            LIMIT 1
        ];

        User standardUser = new User(
            ProfileId = standardProfile.Id,
            LastName = 'TargetFilterStd',
            Email = 'targetfilter.std@example.com',
            Username = 'targetfilter.std+' + System.currentTimeMillis() + '@example.com',
            CompanyName = 'Test Co',
            Alias = 'tgtstd',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US'
        );
        insert standardUser;

        System.runAs(standardUser) {
            Communication_Automation__c automation = new Communication_Automation__c(
                Target_Object__c = 'Account',
                Target_Agencies__c = null,
                Target_Producers__c = null,
                OwnerId = standardUser.Id
            );

            String baseWhere = 'Name != null';

            Test.startTest();
            String result = RI_CommAutomationTargetFilter.applyTargetFilters(baseWhere, automation);
            Test.stopTest();

            System.assert(result.contains('Name != null'), 'Base where clause should be preserved');
            System.assert(
                result.contains('VRNA__Primary_Producer__c IN'),
                'Producer filter should default to owner when no explicit targets are set'
            );
        }
    }

    @IsTest
    static void testApplyTargetFiltersSkipsOwnerDefaultForAdminOwnedNoTargets() {
        User adminUser = [
            SELECT Id
            FROM User
            WHERE Username = 'unitTestUser@renegadeinsurance.com'
            LIMIT 1
        ];

        System.runAs(adminUser) {
            Communication_Automation__c automation = new Communication_Automation__c(
                Target_Object__c = 'VRNA__Policy__c',
                Target_Agencies__c = null,
                Target_Producers__c = null,
                OwnerId = adminUser.Id
            );

            String baseWhere = 'VRNA__Status__c = \'Pending\'';

            Test.startTest();
            String result = RI_CommAutomationTargetFilter.applyTargetFilters(baseWhere, automation);
            Test.stopTest();

            System.assertEquals(
                baseWhere,
                result,
                'Admin-owned automation with no targets should not add default owner producer filter'
            );
        }
    }

    @IsTest
    static void testApplyTargetFiltersUnsupportedTargetObjectReturnsBaseClause() {
        User adminUser = [
            SELECT Id
            FROM User
            WHERE Username = 'unitTestUser@renegadeinsurance.com'
            LIMIT 1
        ];

        System.runAs(adminUser) {
            Communication_Automation__c automation = new Communication_Automation__c(
                Target_Object__c = 'Contact',
                Target_Agencies__c = RI_TestUtility.getFakeId(Agency__c.SObjectType),
                Target_Producers__c = RI_TestUtility.getFakeId(User.SObjectType),
                OwnerId = adminUser.Id
            );

            String baseWhere = 'Email != null';

            Test.startTest();
            String result = RI_CommAutomationTargetFilter.applyTargetFilters(baseWhere, automation);
            Test.stopTest();

            // For unsupported objects the filters should not be applied
            System.assertEquals(
                baseWhere,
                result,
                'Unsupported target object should return base where clause unchanged'
            );
        }
    }
}

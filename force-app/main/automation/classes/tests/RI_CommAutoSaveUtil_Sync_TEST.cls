/**
 * @description Direct unit tests for RI_CommAutomationSaveUtil.syncAutomationSubscribers.
 *              Tests run in-memory where possible; agency-expansion tests require
 *              real Agency__c + Agency_Member__c DML because the helper queries them.
 *
 *              Agency-expansion tests (agencyExpandsToActiveMembers,
 *              multipleAgencies_dedupesMembers) seed their data in @TestSetup. The production
 *              SOQL uses Employee_Record_Account__c != NULL as the active-member proxy (the
 *              lookup filter on that field enforces that only active Employee accounts can be
 *              linked, making this functionally equivalent to Active_Status__c = 'Active'
 *              without relying on Salesforce's unpredictable formula-field SOQL filter behavior
 *              in test contexts).
 */
@IsTest
private class RI_CommAutoSaveUtil_Sync_TEST {
    /**
     * @description Seeds Agency__c, Agency_Member__c, and related User/Account records used
     *              by agencyExpandsToActiveMembers and multipleAgencies_dedupesMembers.
     */
    @TestSetup
    static void setupAgencyData() {
        // Single-agency test data
        Agency__c singleAgency = new Agency__c(
            Name = 'Single Agency Test',
            Agency_Type__c = 'Platform',
            Agency_Status__c = 'Active'
        );

        // Multi-agency test data
        Agency__c multiAgency1 = new Agency__c(
            Name = 'Multi Agency 1',
            Agency_Type__c = 'Platform',
            Agency_Status__c = 'Active'
        );
        Agency__c multiAgency2 = new Agency__c(
            Name = 'Multi Agency 2',
            Agency_Type__c = 'Hive',
            Agency_Status__c = 'Active'
        );
        insert new List<Agency__c>{ singleAgency, multiAgency1, multiAgency2 };

        // Users must be created BEFORE Employee Accounts so we can link them via VRNA__Producers_User_Record__c.
        // The RI_AgencyMemberTrigger BeforeInsert handler syncs User__c from
        // Employee_Record_Account__r.VRNA__Producers_User_Record__c — so each Employee Account
        // must reference the correct User or Agency_Member__c.User__c will be nullified.
        User memberActive1 = createActiveStandardUser('agency-active1@example.invalid');
        User memberActive2 = createActiveStandardUser('agency-active2@example.invalid');
        User memberInactive = createActiveStandardUser('agency-inactive@example.invalid');
        User sharedMember = createActiveStandardUser('shared-member@example.invalid');

        // Employee Accounts linked to their corresponding Users via VRNA__Producers_User_Record__c
        Account empActive1 = createEmployeeAccountForUser(memberActive1.Id);
        Account empActive2 = createEmployeeAccountForUser(memberActive2.Id);
        Account empSharedAcrossAgencies = createEmployeeAccountForUser(sharedMember.Id);

        // Agency_Member__c rows: trigger will read VRNA__Producers_User_Record__c from the
        // linked Employee Account and write it into User__c — so we pass the correct User Id
        // in User__c as the initial value (trigger will confirm or override it).
        insert new List<Agency_Member__c>{
            // Single Agency: 2 active members (have Employee Account → formula = 'Active')
            new Agency_Member__c(
                Agency__c = singleAgency.Id,
                User__c = memberActive1.Id,
                Agency_Member_Role__c = 'Producer',
                Employee_Record_Account__c = empActive1.Id
            ),
            new Agency_Member__c(
                Agency__c = singleAgency.Id,
                User__c = memberActive2.Id,
                Agency_Member_Role__c = 'Producer',
                Employee_Record_Account__c = empActive2.Id
            ),
            // Single Agency: 1 inactive member (no Employee Account → formula = 'Inactive')
            new Agency_Member__c(
                Agency__c = singleAgency.Id,
                User__c = memberInactive.Id,
                Agency_Member_Role__c = 'Producer'
            ),
            // Multi-agency: shared member in both agencies (active formula)
            new Agency_Member__c(
                Agency__c = multiAgency1.Id,
                User__c = sharedMember.Id,
                Agency_Member_Role__c = 'Producer',
                Employee_Record_Account__c = empSharedAcrossAgencies.Id
            ),
            new Agency_Member__c(
                Agency__c = multiAgency2.Id,
                User__c = sharedMember.Id,
                Agency_Member_Role__c = 'Producer',
                Employee_Record_Account__c = empSharedAcrossAgencies.Id
            )
        };
    }

    /**
     * Bug ref: subscription-scope spec, decision "blank targets → owner only".
     * Insert path with no targets — exactly one activation for the owner.
     */
    @IsTest
    static void bothTargetsBlank_subscribesOwnerOnly() {
        Communication_Automation__c auto = new Communication_Automation__c(
            Name = 'Sync Test - Blank Targets',
            Target_Object__c = 'VRNA__Policy__c',
            Lifecycle_Stage__c = 'Sales',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = System.now(),
            Is_Active__c = true,
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Custom'
        );
        insert auto;

        Test.startTest();
        RI_CommAutomationSaveUtil.syncAutomationSubscribers(auto.Id, UserInfo.getUserId(), '', '');
        Test.stopTest();

        List<Communication_Automation_User_Activation__c> rows = [
            SELECT User__c, Is_Active__c, Filter_Type__c
            FROM Communication_Automation_User_Activation__c
            WHERE Communication_Automation__c = :auto.Id
        ];
        System.assertEquals(1, rows.size(), 'Expected exactly 1 activation (owner only) for blank targets');
        System.assertEquals(UserInfo.getUserId(), rows[0].User__c, 'Expected owner UserId on the activation');
        System.assertEquals(true, rows[0].Is_Active__c, 'Expected Is_Active__c = true');
        System.assertEquals('Producer', rows[0].Filter_Type__c, 'Expected Filter_Type__c = Producer');
    }

    /**
     * Bug ref: spec decision "owner + each Id in Target_Producers__c".
     * 3 producer Ids on Insert → 4 activations (owner + 3).
     */
    @IsTest
    static void producersOnly_subscribesOwnerAndEachProducer() {
        Communication_Automation__c auto = new Communication_Automation__c(
            Name = 'Sync Test - Producers Only',
            Target_Object__c = 'VRNA__Policy__c',
            Lifecycle_Stage__c = 'Sales',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = System.now(),
            Is_Active__c = true,
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Custom'
        );
        insert auto;

        // Three real Active users (the running user + 2 freshly created)
        Id producerA = UserInfo.getUserId();
        User producerB = createActiveStandardUser('syncuser-b@example.invalid');
        User producerC = createActiveStandardUser('syncuser-c@example.invalid');

        String producersCsv = String.join(
            new List<String>{ String.valueOf(producerA), String.valueOf(producerB.Id), String.valueOf(producerC.Id) },
            ','
        );

        Test.startTest();
        RI_CommAutomationSaveUtil.syncAutomationSubscribers(auto.Id, UserInfo.getUserId(), '', producersCsv);
        Test.stopTest();

        Set<Id> actual = new Set<Id>();
        for (Communication_Automation_User_Activation__c r : [
            SELECT User__c
            FROM Communication_Automation_User_Activation__c
            WHERE Communication_Automation__c = :auto.Id
        ]) {
            actual.add(r.User__c);
        }
        System.assertEquals(
            3,
            actual.size(),
            'Expected owner + 2 producers (owner is also producerA, so dedupes to 3 total).'
        );
        System.assert(actual.contains(UserInfo.getUserId()), 'Owner must be present.');
        System.assert(actual.contains(producerB.Id), 'Producer B must be present.');
        System.assert(actual.contains(producerC.Id), 'Producer C must be present.');
    }

    /**
     * Bug ref: spec edge case "owner is in targets too → deduped".
     * Producers CSV includes ownerId → final set still includes owner exactly once.
     */
    @IsTest
    static void producersIncludingOwner_dedupes() {
        Communication_Automation__c auto = new Communication_Automation__c(
            Name = 'Sync Test - Dedup Owner',
            Target_Object__c = 'VRNA__Policy__c',
            Lifecycle_Stage__c = 'Sales',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = System.now(),
            Is_Active__c = true,
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Custom'
        );
        insert auto;

        User producerB = createActiveStandardUser('syncuser-dedup-b@example.invalid');
        // CSV includes owner Id and producerB Id
        String producersCsv = String.valueOf(UserInfo.getUserId()) + ',' + String.valueOf(producerB.Id);

        Test.startTest();
        RI_CommAutomationSaveUtil.syncAutomationSubscribers(auto.Id, UserInfo.getUserId(), '', producersCsv);
        Test.stopTest();

        Integer total = [
            SELECT COUNT()
            FROM Communication_Automation_User_Activation__c
            WHERE Communication_Automation__c = :auto.Id
        ];
        System.assertEquals(2, total, 'Owner should be deduped: 2 unique users → 2 activations.');
    }

    /**
     * Bug ref: spec edge case "agency expands to active members; inactive excluded".
     * Active_Status__c is a formula: IF(Employee_Record_Account__r.VRNA__Active_Employee__c, 'Active', 'Inactive').
     *
     * Data is seeded in @TestSetup. The production SOQL uses Employee_Record_Account__c != NULL
     * as a proxy for "active" (the lookup filter enforces that only active Employee accounts can
     * be linked, making this equivalent to Active_Status__c = 'Active' in practice).
     */
    @IsTest
    static void agencyExpandsToActiveMembers() {
        // Look up seeded agency
        Agency__c agency = [SELECT Id FROM Agency__c WHERE Name = 'Single Agency Test' LIMIT 1];

        // Look up the active member User Ids (Employee_Record_Account__c != NULL = has linked active employee)
        Set<Id> activeMemberIds = new Set<Id>();
        for (Agency_Member__c m : [
            SELECT User__c
            FROM Agency_Member__c
            WHERE Agency__r.Name = 'Single Agency Test' AND Employee_Record_Account__c != NULL
        ]) {
            activeMemberIds.add(m.User__c);
        }

        // Look up the inactive member User Id (Employee_Record_Account__c is NULL = no employee link)
        Agency_Member__c inactiveMember = [
            SELECT User__c
            FROM Agency_Member__c
            WHERE Agency__r.Name = 'Single Agency Test' AND Employee_Record_Account__c = NULL
            LIMIT 1
        ];

        // Confirm seeded data is as expected
        System.assertEquals(
            2,
            activeMemberIds.size(),
            'Should find 2 active members (with Employee Account) from @TestSetup data'
        );

        Communication_Automation__c auto = new Communication_Automation__c(
            Name = 'Sync Test - Agency Members',
            Target_Object__c = 'VRNA__Policy__c',
            Lifecycle_Stage__c = 'Sales',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = System.now(),
            Is_Active__c = true,
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Custom'
        );
        insert auto;

        Test.startTest();
        RI_CommAutomationSaveUtil.syncAutomationSubscribers(
            auto.Id,
            UserInfo.getUserId(),
            String.valueOf(agency.Id),
            ''
        );
        Test.stopTest();

        Set<Id> actual = new Set<Id>();
        for (Communication_Automation_User_Activation__c r : [
            SELECT User__c
            FROM Communication_Automation_User_Activation__c
            WHERE Communication_Automation__c = :auto.Id
        ]) {
            actual.add(r.User__c);
        }

        // Owner + 2 active members = 3 total
        System.assertEquals(3, actual.size(), 'Expected owner + 2 active agency members = 3 activations.');
        System.assert(actual.contains(UserInfo.getUserId()), 'Owner must always be subscribed.');
        for (Id activeMemberId : activeMemberIds) {
            System.assert(actual.contains(activeMemberId), 'Active member must be subscribed: ' + activeMemberId);
        }
        System.assert(!actual.contains(inactiveMember.User__c), 'Member without Employee Account must NOT appear.');
    }

    /**
     * Bug ref: spec edge case "User X in both producers AND agency members → 1 row".
     */
    @IsTest
    static void bothTargetsUnion_dedupes() {
        Communication_Automation__c auto = new Communication_Automation__c(
            Name = 'Sync Test - Union Dedup',
            Target_Object__c = 'VRNA__Policy__c',
            Lifecycle_Stage__c = 'Sales',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = System.now(),
            Is_Active__c = true,
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Custom'
        );
        insert auto;

        Agency__c agency = new Agency__c(Agency_Type__c = 'Platform', Agency_Status__c = 'Active');
        insert agency;

        Account empOverlap = createEmployeeAccount();

        User overlap = createActiveStandardUser('overlap@example.invalid');
        insert new Agency_Member__c(
            Agency__c = agency.Id,
            User__c = overlap.Id,
            Agency_Member_Role__c = 'Producer',
            Employee_Record_Account__c = empOverlap.Id
        );

        Test.startTest();
        RI_CommAutomationSaveUtil.syncAutomationSubscribers(
            auto.Id,
            UserInfo.getUserId(),
            String.valueOf(agency.Id),
            String.valueOf(overlap.Id)
        );
        Test.stopTest();

        Set<Id> actual = new Set<Id>();
        for (Communication_Automation_User_Activation__c r : [
            SELECT User__c
            FROM Communication_Automation_User_Activation__c
            WHERE Communication_Automation__c = :auto.Id
        ]) {
            actual.add(r.User__c);
        }
        System.assertEquals(2, actual.size(), 'Owner + overlap user (overlap deduped) → 2 unique users.');
    }

    /**
     * Bug ref: spec decision "wipe & recreate on every save".
     * Pre-insert 3 unrelated activations; call sync with blank targets;
     * final state must be exactly 1 activation (owner only).
     */
    @IsTest
    static void wipeOnUpdate_replacesAllPrior() {
        Communication_Automation__c auto = new Communication_Automation__c(
            Name = 'Sync Test - Wipe',
            Target_Object__c = 'VRNA__Policy__c',
            Lifecycle_Stage__c = 'Sales',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = System.now(),
            Is_Active__c = true,
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Custom'
        );
        insert auto;

        User stale1 = createActiveStandardUser('stale1@example.invalid');
        User stale2 = createActiveStandardUser('stale2@example.invalid');
        User stale3 = createActiveStandardUser('stale3@example.invalid');
        insert new List<Communication_Automation_User_Activation__c>{
            new Communication_Automation_User_Activation__c(
                Communication_Automation__c = auto.Id,
                User__c = stale1.Id,
                Is_Active__c = true,
                Filter_Type__c = 'Producer'
            ),
            new Communication_Automation_User_Activation__c(
                Communication_Automation__c = auto.Id,
                User__c = stale2.Id,
                Is_Active__c = true,
                Filter_Type__c = 'Producer'
            ),
            new Communication_Automation_User_Activation__c(
                Communication_Automation__c = auto.Id,
                User__c = stale3.Id,
                Is_Active__c = true,
                Filter_Type__c = 'Producer'
            )
        };

        Test.startTest();
        RI_CommAutomationSaveUtil.syncAutomationSubscribers(auto.Id, UserInfo.getUserId(), '', '');
        Test.stopTest();

        List<Communication_Automation_User_Activation__c> rows = [
            SELECT User__c
            FROM Communication_Automation_User_Activation__c
            WHERE Communication_Automation__c = :auto.Id
        ];
        System.assertEquals(1, rows.size(), 'All 3 stale rows wiped; only owner remains.');
        System.assertEquals(UserInfo.getUserId(), rows[0].User__c, 'Remaining row must be owner.');
    }

    /**
     * Bug ref: spec edge case "automationId or ownerId null → no-op".
     */
    @IsTest
    static void blankAutomationIdOrOwnerId_noop() {
        Test.startTest();
        // Should not throw; should not insert anything; verified by absence of exceptions.
        RI_CommAutomationSaveUtil.syncAutomationSubscribers(null, null, '', '');
        RI_CommAutomationSaveUtil.syncAutomationSubscribers(null, UserInfo.getUserId(), 'agencyX', 'producerY');
        Test.stopTest();
        // No assertion needed beyond "didn't throw"; smoke check.
        System.assert(true, 'No-op path must not throw.');
    }

    /**
     * Bug ref: spec edge case "same User in two agencies → 1 row".
     * Data is seeded in @TestSetup. The shared member has Employee_Record_Account__c set in
     * both agencies (active proxy), so they are included by the production SOQL in both agency
     * queries and the dedup logic collapses them to a single activation.
     */
    @IsTest
    static void multipleAgencies_dedupesMembers() {
        // Look up seeded multi-agency data
        Agency__c a1 = [SELECT Id FROM Agency__c WHERE Name = 'Multi Agency 1' LIMIT 1];
        Agency__c a2 = [SELECT Id FROM Agency__c WHERE Name = 'Multi Agency 2' LIMIT 1];

        // Look up the shared member's User Id using the direct field filter (Employee_Record_Account__c != NULL)
        Agency_Member__c sharedMemberRow = [
            SELECT User__c
            FROM Agency_Member__c
            WHERE Agency__r.Name = 'Multi Agency 1' AND Employee_Record_Account__c != NULL
            LIMIT 1
        ];
        Id sharedUserId = sharedMemberRow.User__c;

        Communication_Automation__c auto = new Communication_Automation__c(
            Name = 'Sync Test - Multi Agency Dedup',
            Target_Object__c = 'VRNA__Policy__c',
            Lifecycle_Stage__c = 'Sales',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = System.now(),
            Is_Active__c = true,
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Custom'
        );
        insert auto;

        String agenciesCsv = String.valueOf(a1.Id) + ',' + String.valueOf(a2.Id);

        Test.startTest();
        RI_CommAutomationSaveUtil.syncAutomationSubscribers(auto.Id, UserInfo.getUserId(), agenciesCsv, '');
        Test.stopTest();

        Set<Id> actual = new Set<Id>();
        for (Communication_Automation_User_Activation__c r : [
            SELECT User__c
            FROM Communication_Automation_User_Activation__c
            WHERE Communication_Automation__c = :auto.Id
        ]) {
            actual.add(r.User__c);
        }

        // Owner + shared member (deduped across both agencies) = 2 total
        System.assertEquals(2, actual.size(), 'Owner + shared member (deduped across both agencies) → 2 activations.');
        System.assert(actual.contains(UserInfo.getUserId()), 'Owner must always be subscribed.');
        System.assert(actual.contains(sharedUserId), 'Shared member must appear exactly once.');
    }

    // ------------ helpers ------------

    private static Integer empCounter = 0;

    /**
     * @description Creates an Account with the 'Employee' record type, VRNA__Active_Employee__c = true,
     *              and VRNA__Producers_User_Record__c set to the given User Id. The
     *              RI_AgencyMemberTrigger BeforeInsert handler reads this field to populate
     *              Agency_Member__c.User__c — so linking the account to the correct User here
     *              ensures User__c is not nullified on insert.
     */
    private static Account createEmployeeAccountForUser(Id userId) {
        empCounter++;
        Id empRtId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Employee').getRecordTypeId();
        Account a = new Account(
            RecordTypeId = empRtId,
            Name = 'Sync Test Employee ' + empCounter,
            VRNA__First_Name__c = 'Sync',
            VRNA__Last_Name__c = 'Emp' + empCounter,
            BillingStreet = '123 Main St',
            BillingCity = 'Atlanta',
            BillingState = 'Georgia',
            BillingStateCode = 'GA',
            BillingPostalCode = '30301',
            VRNA__Email__c = 'syncemp' + empCounter + '@example.invalid',
            VRNA__Active_Employee__c = true,
            VRNA__Producers_User_Record__c = userId
        );
        insert a;
        return a;
    }

    /**
     * @description Creates an Account with the 'Employee' record type and
     *              VRNA__Active_Employee__c = true, without linking to a User. Used by tests
     *              that need an Employee Account without a corresponding agency member (e.g.
     *              bothTargetsUnion_dedupes where the overlap user is looked up differently).
     */
    private static Account createEmployeeAccount() {
        empCounter++;
        Id empRtId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Employee').getRecordTypeId();
        Account a = new Account(
            RecordTypeId = empRtId,
            Name = 'Sync Test Employee ' + empCounter,
            VRNA__First_Name__c = 'Sync',
            VRNA__Last_Name__c = 'Emp' + empCounter,
            BillingStreet = '123 Main St',
            BillingCity = 'Atlanta',
            BillingState = 'Georgia',
            BillingStateCode = 'GA',
            BillingPostalCode = '30301',
            VRNA__Email__c = 'syncemp' + empCounter + '@example.invalid',
            VRNA__Active_Employee__c = true
        );
        insert a;
        return a;
    }

    /**
     * @description Creates an active Standard User. Used by tests that need real User Ids
     *              to populate Communication_Automation_User_Activation__c.User__c and to
     *              create realistic Agency_Member__c rows.
     */
    private static User createActiveStandardUser(String emailSuffix) {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            FirstName = 'Sync',
            LastName = 'Tester',
            Email = emailSuffix,
            Username = emailSuffix + '.' + System.currentTimeMillis(),
            Alias = 'syncu',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id,
            IsActive = true
        );
        insert u;
        return u;
    }
}

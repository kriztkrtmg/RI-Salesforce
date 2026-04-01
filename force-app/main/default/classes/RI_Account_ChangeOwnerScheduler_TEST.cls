@IsTest
private class RI_Account_ChangeOwnerScheduler_TEST {
    @IsTest
    static void testExecute() {
        // Create a test data
        User adminUser;
        User producerUser;

        // Query without IsActive filter to match what the scheduler constructor does
        List<User> verunaAdminUsers = [SELECT Id, IsActive FROM User WHERE Name = 'Veruna Admin' LIMIT 1];
        User verunaAdminUser = verunaAdminUsers.isEmpty() ? null : verunaAdminUsers[0];
        // Query without IsActive filter to match what the source class does
        List<User> unclaimedAccountUsers = [SELECT Id, IsActive FROM User WHERE Name = 'Unclaimed Account' LIMIT 1];
        User unclaimedAccountUser = unclaimedAccountUsers.isEmpty() ? null : unclaimedAccountUsers[0];

        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

        User someProducerUser = RI_TestUtility.createUser('New', 'Producer', profileId);
        someProducerUser.Id = null;
        someProducerUser.Username = 'someproducer@yopmail.com';
        someProducerUser.Email = 'someproducer@yopmail.com';
        insert someProducerUser;

        if (unclaimedAccountUser != null && unclaimedAccountUser.IsActive) {
            producerUser = unclaimedAccountUser;
        } else if (unclaimedAccountUser != null && !unclaimedAccountUser.IsActive) {
            // Existing user is inactive — activate it; use Savepoint to retry on row lock
            Savepoint sp = Database.setSavepoint();
            try {
                unclaimedAccountUser.IsActive = true;
                update unclaimedAccountUser;
                producerUser = unclaimedAccountUser;
            } catch (DmlException e) {
                Database.rollback(sp);
                // Row lock or other DML error — create a fresh user instead
                producerUser = RI_TestUtility.createUser('Unclaimed', 'Account', profileId);
                producerUser.Id = null;
                producerUser.Username = 'unclaimed.account.test@yopmail.com';
                producerUser.Email = 'unclaimed.account.test@yopmail.com';
                insert producerUser;
            }
        } else {
            producerUser = RI_TestUtility.createUser('Unclaimed', 'Account', profileId);
            producerUser.Id = null;
            insert producerUser;
        }

        if (verunaAdminUser != null) {
            if (!verunaAdminUser.IsActive) {
                verunaAdminUser.IsActive = true;
                update verunaAdminUser;
            }
            adminUser = verunaAdminUser;
        } else {
            adminUser = RI_TestUtility.createAdminUser();
            adminUser.FirstName = 'Veruna';
            adminUser.LastName = 'Admin';
            update adminUser;
        }

        List<Account> testAccounts = new List<Account>();
        List<VRNA__Policy__c> testPolicies = new List<VRNA__Policy__c>();

        Account testAccountOne;
        Account testAccountTwo;
        Account testAccountThree;

        VRNA__Policy__c testPolicyOne;
        VRNA__Policy__c testPolicyTwo;
        VRNA__Policy__c testPolicyThree;
        VRNA__Policy__c testPolicyFour;

        Id accountSuspect = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
            .get('Individual_Account_Suspect_Prospect')
            .getRecordTypeId();

        testAccountOne = RI_TestUtility.createAccount('TestAccount One');
        testAccountOne.VRNA__First_Name__c = 'TestAccount';
        testAccountOne.VRNA__Last_Name__c = 'One';
        testAccountOne.VRNA__Email__c = 'testaccount.one@example.com';
        testAccountOne.Phone = '7776665555';
        testAccountOne.RecordTypeId = accountSuspect;
        testAccounts.add(testAccountOne);

        testAccountTwo = RI_TestUtility.createAccount('TestAccount Two');
        testAccountTwo.VRNA__First_Name__c = 'TestAccount';
        testAccountTwo.VRNA__Last_Name__c = 'Two';
        testAccountTwo.VRNA__Email__c = 'testaccount.two@example.com';
        testAccountTwo.Phone = '8887776666';
        testAccountTwo.RecordTypeId = accountSuspect;
        testAccounts.add(testAccountTwo);

        testAccountThree = RI_TestUtility.createAccount('TestAccount Three');
        testAccountThree.VRNA__First_Name__c = 'TestAccount';
        testAccountThree.VRNA__Last_Name__c = 'Three';
        testAccountThree.VRNA__Email__c = 'testaccount.three@example.com';
        testAccountThree.Phone = '8887775555';
        testAccountThree.RecordTypeId = accountSuspect;
        testAccounts.add(testAccountThree);

        System.runAs(producerUser) {
            insert testAccounts;

            // Create policy for testAccountOne owned by unclaimedAccountUser
            testPolicyOne = RI_TestUtility.createPolicy(testAccountOne.Id, null, false);
            testPolicyOne.VRNA__Effective_Date__c = System.today().addDays(-15);
            testPolicyOne.VRNA__Branch__c = ''; // Set to empty string to avoid flow error
            testPolicyOne.Related_Branch__c = null; // Set directly to avoid flow lookup
            testPolicyOne.VRNA__Agency__c = 'TestAgency'; // Pre-populate to avoid SOQL query
            testPolicyOne.VRNA__Branch__c = 'TestBranch'; // Pre-populate to avoid SOQL query
            testPolicies.add(testPolicyOne);
        }

        System.runAs(adminUser) {
            testPolicyTwo = RI_TestUtility.createPolicy(testAccountTwo.Id, null, false);
            testPolicyTwo.VRNA__Effective_Date__c = System.today();
            testPolicyTwo.VRNA__Branch__c = ''; // Set to empty string to avoid flow error
            testPolicyTwo.Related_Branch__c = null; // Set directly to avoid flow lookup
            testPolicyTwo.VRNA__Agency__c = 'TestAgency'; // Pre-populate to avoid SOQL query
            testPolicyTwo.VRNA__Branch__c = 'TestBranch'; // Pre-populate to avoid SOQL query
            testPolicies.add(testPolicyTwo);

            testPolicyThree = RI_TestUtility.createPolicy(testAccountThree.Id, null, false);
            testPolicyThree.VRNA__Effective_Date__c = System.today().addDays(-15);
            testPolicyThree.VRNA__Branch__c = ''; // Set to empty string to avoid flow error
            testPolicyThree.Related_Branch__c = null; // Set directly to avoid flow lookup
            testPolicyThree.VRNA__Agency__c = 'TestAgency'; // Pre-populate to avoid SOQL query
            testPolicyThree.VRNA__Branch__c = 'TestBranch'; // Pre-populate to avoid SOQL query
            testPolicies.add(testPolicyThree);

            insert testPolicies;
        }

        System.runAs(adminUser) {
            AccountShare newAccountShare = new AccountShare(
                AccountId = testAccountThree.Id,
                UserOrGroupId = someProducerUser.Id,
                AccountAccessLevel = 'Edit',
                OpportunityAccessLevel = 'Edit',
                RowCause = 'Manual'
            );
            insert newAccountShare;
        }

        System.runAs(someProducerUser) {
            testPolicyFour = RI_TestUtility.createPolicy(testAccountThree.Id, null, false);
            testPolicyFour.VRNA__Effective_Date__c = System.today().addDays(-15);
            testPolicyFour.VRNA__Branch__c = ''; // Set to empty string to avoid flow error
            testPolicyFour.Related_Branch__c = null; // Set directly to avoid flow lookup
            testPolicyFour.VRNA__Agency__c = 'TestAgency'; // Pre-populate to avoid SOQL query
            testPolicyFour.VRNA__Branch__c = 'TestBranch'; // Pre-populate to avoid SOQL query
            insert testPolicyFour;
        }

        System.runAs(adminUser) {
            // Execution - Execute the batch class
            Test.startTest();
            RI_Account_ChangeOwnerScheduler batchInstance = new RI_Account_ChangeOwnerScheduler();
            Database.executeBatch(batchInstance);
            Test.stopTest();

            // Verification - Assert the outcomes
            Account accountOneAfterExecution = [
                SELECT Id, OwnerId
                FROM Account
                WHERE Id = :testAccountOne.Id
            ];
            System.assertEquals(
                adminUser.Id,
                accountOneAfterExecution.OwnerId,
                'Owner Should be updated to Veruna Admin'
            );

            Account accountTwoAfterExecution = [
                SELECT Id, OwnerId
                FROM Account
                WHERE Id = :testAccountTwo.Id
            ];
            System.assertEquals(
                producerUser.Id,
                accountTwoAfterExecution.OwnerId,
                'Owner Should Remain Intact Because Criteria Were Not Met'
            );

            Account accountThreeAfterExecution = [
                SELECT Id, OwnerId
                FROM Account
                WHERE Id = :testAccountThree.Id
            ];
            System.assertEquals(
                producerUser.Id,
                accountThreeAfterExecution.OwnerId,
                'Owner Should Remain Intact Because Criteria Were Not Met'
            );
        }
    }
}

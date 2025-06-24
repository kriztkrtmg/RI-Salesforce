@IsTest
private class RI_Account_SetInsuredUrl_TEST {
    @TestSetup
    static void setupTestData() {
        RI_Crypto_Key__c setting = new RI_Crypto_Key__c();
        setting.Key__c = 'ahQG8T9cIqXGXUw6HmT88E7qu24kYKi4RCjEVqVBoik=';
        insert setting;

        // Create test accounts
        Account acc1 = RI_TestUtility.createAccount('Test Account1');
        acc1.VRNA__First_Name__c = 'FirstName1';
        acc1.VRNA__Last_Name__c = 'LastName1';
        acc1.Agency__c = null;
        acc1.Branch__c = null;
        acc1.VRNA__Email__c = 'test1@example.com';
        acc1.Phone = '1234567890';
        acc1.Insured_App_Link__c = null;

        Account acc2 = RI_TestUtility.createAccount('Test Account2');
        acc2.VRNA__First_Name__c = 'FirstName2';
        acc2.VRNA__Last_Name__c = 'LastName2';
        acc2.Agency__c = null;
        acc2.Branch__c = null;
        acc2.VRNA__Email__c = 'test2@example.com';
        acc2.Phone = '1987654321';
        acc2.Insured_App_Link__c = null;

        insert new List<Account>{ acc1, acc2 };

        // Create a user for Primary Producer
        User primaryProducer = RI_TestUtility.createUser('Primary', 'Producer', UserInfo.getProfileId(), false);
        primaryProducer.VRNA__Producer__c = true;
        primaryProducer.Username = 'PrimaryProducer123@test.com';
        primaryProducer.Email = 'PrimaryProducer123@test.com';
        insert primaryProducer;

        // Create a user for Account Manager
        User accountManager = RI_TestUtility.createUser('Account', 'Manager', UserInfo.getProfileId(), false);
        accountManager.VRNA__Account_Manager__c = true;
        accountManager.Username = 'AccountManager123@test.com';
        accountManager.Email = 'AccountManager123@test.com';
        insert accountManager;

        // Update accounts with different scenarios
        acc1.VRNA__Primary_Producer__c = primaryProducer.Id;
        acc2.VRNA__Account_Manager__c = accountManager.Id;
        update new List<Account>{ acc1, acc2 };
    }

    @IsTest
    static void testSetInsuredUrl() {
        // Get test accounts
        List<Account> testAccounts = [SELECT Id FROM Account];
        List<Id> accountIds = new List<Id>();
        for (Account acc : testAccounts) {
            accountIds.add(acc.Id);
        }

        Test.startTest();
        RI_Account_SetInsuredUrl.setInsuredUrl(accountIds);
        Test.stopTest();

        // Verify results
        List<Account> updatedAccounts = [SELECT Id, Insured_App_Link__c FROM Account];
        System.assertEquals(2, updatedAccounts.size(), 'Expected 2 accounts to be updated');

        for (Account acc : updatedAccounts) {
            System.assertNotEquals(null, acc.Insured_App_Link__c, 'Customer App Link should not be null');
            System.assert(
                acc.Insured_App_Link__c.startsWith(Label.Insured_App_Base_URL),
                'Customer App Link should start with the base URL'
            );
        }
    }

    @IsTest
    static void testProducerDetails() {
        // Test account with Primary Producer
        Account accWithPrimaryProducer = [
            SELECT Id, VRNA__Primary_Producer__c
            FROM Account
            WHERE VRNA__Primary_Producer__c != NULL
            LIMIT 1
        ];

        Test.startTest();
        RI_Account_SetInsuredUrl.setInsuredUrl(new List<Id>{ accWithPrimaryProducer.Id });
        Test.stopTest();

        Account updatedAcc = [SELECT Id, Insured_App_Link__c FROM Account WHERE Id = :accWithPrimaryProducer.Id];
        System.assertNotEquals(
            null,
            updatedAcc.Insured_App_Link__c,
            'Customer App Link should not be null for account with Primary Producer'
        );
    }

    @IsTest
    static void testAccountManagerDetails() {
        // Test account with Account Manager
        Account accWithAccountManager = [
            SELECT Id, VRNA__Account_Manager__c
            FROM Account
            WHERE VRNA__Account_Manager__c != NULL
            LIMIT 1
        ];

        Test.startTest();
        RI_Account_SetInsuredUrl.setInsuredUrl(new List<Id>{ accWithAccountManager.Id });
        Test.stopTest();

        Account updatedAcc = [SELECT Id, Insured_App_Link__c FROM Account WHERE Id = :accWithAccountManager.Id];
        System.assertNotEquals(
            null,
            updatedAcc.Insured_App_Link__c,
            'Customer App Link should not be null for account with Account Manager'
        );
    }

    @IsTest
    static void testOwnerDetails() {
        // Test account with only Owner (no Primary Producer or Account Manager)
        Account accWithOnlyOwner = [
            SELECT Id, VRNA__Primary_Producer__c, VRNA__Account_Manager__c
            FROM Account
            LIMIT 1
        ];
        accWithOnlyOwner.VRNA__Primary_Producer__c = null;
        accWithOnlyOwner.VRNA__Account_Manager__c = null;
        update accWithOnlyOwner;

        Test.startTest();
        RI_Account_SetInsuredUrl.setInsuredUrl(new List<Id>{ accWithOnlyOwner.Id });
        Test.stopTest();

        Account updatedAcc = [SELECT Id, Insured_App_Link__c FROM Account WHERE Id = :accWithOnlyOwner.Id];
        System.assertNotEquals(
            null,
            updatedAcc.Insured_App_Link__c,
            'Customer App Link should not be null for account with only Owner'
        );
    }
}

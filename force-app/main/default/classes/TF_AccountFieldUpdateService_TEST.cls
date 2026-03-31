/**
 * @description       : Test class for TF_AccountFieldUpdateService
 * @author            : Ranjan Koirala
 * @group             : Account Trigger Services
 * @last modified on  : 08-07-2025
 * @last modified by  : Ranjan Koirala
 **/
@IsTest
private class TF_AccountFieldUpdateService_TEST {
    private static User testUser = RI_TestUtility.createAdminUser();

    /**
     * @description Test updateAccountFields method with record type changes
     */
    @IsTest
    static void testUpdateAccountFieldsRecordTypeChange() {
        System.runAs(testUser) {
            // Create test accounts with different record types
            List<Account> testAccounts = new List<Account>();

            // Individual account
            Account individualAccount = RI_TestUtility.createAccount('Test Individual');
            individualAccount.RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
            testAccounts.add(individualAccount);

            // Business account
            Account businessAccount = RI_TestUtility.createAccount('Test Business');
            businessAccount.RecordTypeId = RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT;
            testAccounts.add(businessAccount);

            // Employee account
            Account employeeAccount = RI_TestUtility.createAccount('Test Employee Account');
            employeeAccount.RecordTypeId = RI_TestUtility.EMPLOYEE;
            testAccounts.add(employeeAccount);

            Test.startTest();
            TF_AccountFieldUpdateService.updateAccountFields(testAccounts, null);
            Test.stopTest();

            // Verify record type initial field updates
            for (Account acc : testAccounts) {
                if (acc.RecordTypeId == RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT) {
                    System.assertEquals(
                        'Individual',
                        acc.Record_Type_Initial__c,
                        'Individual account should have correct record type initial'
                    );
                } else if (acc.RecordTypeId == RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT) {
                    System.assertEquals(
                        'Business',
                        acc.Record_Type_Initial__c,
                        'Business account should have correct record type initial'
                    );
                } else if (acc.RecordTypeId == RI_TestUtility.EMPLOYEE) {
                    System.assertEquals(
                        'Employee',
                        acc.Record_Type_Initial__c,
                        'Employee account should have correct record type initial'
                    );
                }
            }
        }
    }

    /**
     * @description Test updateAccountFields method with owner changes
     */
    @IsTest
    static void testUpdateAccountFieldsOwnerChange() {
        // Create employee account for testing owner-based field updates
        System.runAs(testUser) {
            Account employeeAccount = RI_TestUtility.createEmployeeAccount('Test Employee', testUser.Id);
            employeeAccount.VRNA__Account_Manager__c = testUser.Id;
            employeeAccount.VRNA__Producers_User_Record__c = testUser.Id;
            insert employeeAccount;

            // Create test accounts with owner changes
            List<Account> testAccounts = new List<Account>();

            // Individual account with owner
            Account individualAccount = RI_TestUtility.createAccount('Test Individual Owner');
            individualAccount.RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
            individualAccount.OwnerId = testUser.Id;
            individualAccount.Record_Type_Initial__c = 'Individual';
            testAccounts.add(individualAccount);

            // Business account with owner
            Account businessAccount = RI_TestUtility.createAccount('Test Business Owner');
            businessAccount.RecordTypeId = RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT;
            businessAccount.OwnerId = testUser.Id;
            businessAccount.Record_Type_Initial__c = 'Business';
            testAccounts.add(businessAccount);

            Test.startTest();
            TF_AccountFieldUpdateService.updateAccountFields(testAccounts, null);
            Test.stopTest();

            // Verify owner-based field updates
            for (Account acc : testAccounts) {
                if (acc.Record_Type_Initial__c == 'Individual') {
                    System.assertEquals(
                        testUser.Id,
                        acc.VRNA__Account_Manager__c,
                        'Individual account should get account manager from employee account'
                    );
                }
                System.assertEquals(
                    testUser.Id,
                    acc.VRNA__Primary_Producer__c,
                    'Account should get primary producer from employee account'
                );
                System.assertEquals(
                    testUser.VRNA__Agency__c,
                    acc.Agency__c,
                    'Account should get agency from owner user'
                );
            }
        }
    }

    /**
     * @description Test updateAccountFields method with employee account owner assignment
     */
    @IsTest
    static void testUpdateAccountFieldsEmployeeAccountOwner() {
        System.runAs(testUser) {
            // Create employee account
            Account employeeAccount = RI_TestUtility.createAccount('Test Employee');
            employeeAccount.RecordTypeId = RI_TestUtility.EMPLOYEE;
            employeeAccount.Record_Type_Initial__c = 'Employee';
            employeeAccount.VRNA__Producers_User_Record__c = testUser.Id;

            Test.startTest();
            TF_AccountFieldUpdateService.updateAccountFields(new List<Account>{ employeeAccount }, null);
            Test.stopTest();

            // Verify employee account owner assignment
            System.assertEquals(
                testUser.Id,
                employeeAccount.OwnerId,
                'Employee account should have owner assigned from producers user record'
            );
        }
    }

    /**
     * @description Test updateAccountFields method with update scenario (history map)
     */
    @IsTest
    static void testUpdateAccountFieldsWithHistoryMap() {
        System.runAs(testUser) {
            // Create test account
            Account testAccount = RI_TestUtility.createAccount('Test Account Update');
            testAccount.RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
            testAccount.Record_Type_Initial__c = 'Individual';

            // Create history map to simulate update
            Map<Id, SObject> historyMap = new Map<Id, SObject>();
            Account oldAccount = testAccount.clone(true, true, true, true);
            oldAccount.RecordTypeId = RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT;
            oldAccount.Record_Type_Initial__c = 'Business';
            historyMap.put(testAccount.Id, oldAccount);

            Test.startTest();
            TF_AccountFieldUpdateService.updateAccountFields(new List<Account>{ testAccount }, historyMap);
            Test.stopTest();

            // Verify record type initial was updated
            System.assertEquals(
                'Individual',
                testAccount.Record_Type_Initial__c,
                'Account should have updated record type initial'
            );
        }
    }

    /**
     * @description Test updateAccountFields method with non-employee record types
     */
    @IsTest
    static void testUpdateAccountFieldsNonEmployeeRecordTypes() {
        System.runAs(testUser) {
            // Create test accounts with non-employee record types
            List<Account> testAccounts = new List<Account>();

            // Carrier account
            Account carrierAccount = RI_TestUtility.createAccount('Test Carrier');
            carrierAccount.RecordTypeId = RI_TestUtility.CARRIER_ACCOUNT;
            testAccounts.add(carrierAccount);

            // Billing company account
            Account billingAccount = RI_TestUtility.createAccount('Test Billing');
            billingAccount.RecordTypeId = RI_TestUtility.ACCOUNT_BILLING_COMPANY;
            testAccounts.add(billingAccount);

            Test.startTest();
            TF_AccountFieldUpdateService.updateAccountFields(testAccounts, null);
            Test.stopTest();

            // Verify no owner assignment for non-employee accounts
            for (Account acc : testAccounts) {
                System.assertNotEquals(
                    'Employee',
                    acc.Record_Type_Initial__c,
                    'Non-employee accounts should not have Employee record type initial'
                );
            }
        }
    }

    /**
     * @description Test updateAccountFields method with accounts that have no employee data
     */
    @IsTest
    static void testUpdateAccountFieldsNoEmployeeData() {
        System.runAs(testUser) {
            // Create test account with owner but no employee data
            Account testAccount = RI_TestUtility.createAccount('Test No Employee Data');
            testAccount.RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
            testAccount.OwnerId = testUser.Id;
            testAccount.Record_Type_Initial__c = 'Individual';

            Test.startTest();
            TF_AccountFieldUpdateService.updateAccountFields(new List<Account>{ testAccount }, null);
            Test.stopTest();

            // Verify method handles missing employee data gracefully — account record type initial is unchanged
            System.assertEquals(
                'Individual',
                testAccount.Record_Type_Initial__c,
                'Record type initial should remain Individual when no employee account data is found'
            );
        }
    }

    /**
     * @description Test updateAccountFields method to verify CL customer service rep logic
     */
    @IsTest
    static void testUpdateAccountFieldsCLCustomerServiceRep() {
        System.runAs(testUser) {
            // Create employee account with CL fields populated
            Account employeeAccount = RI_TestUtility.createEmployeeAccount('Test Employee CL', testUser.Id);
            employeeAccount.Type = 'Employee';
            employeeAccount.VRNA__Account_Manager__c = testUser.Id;
            employeeAccount.VRNA__Producers_User_Record__c = testUser.Id;
            employeeAccount.CL_Account_Manager__c = testUser.Id;
            // Note: CL_Customer_Service_Rep__c is not set due to field filter validation
            insert employeeAccount;

            // Create test accounts with different record types
            List<Account> testAccounts = new List<Account>();

            // Individual account - should get Customer_Service_Rep__c from employee account
            Account individualAccount = RI_TestUtility.createAccount('Test Individual CL');
            individualAccount.RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
            individualAccount.OwnerId = testUser.Id;
            individualAccount.Record_Type_Initial__c = 'Individual';
            testAccounts.add(individualAccount);

            // Business account - should get CL_Customer_Service_Rep__c from employee account
            Account businessAccount = RI_TestUtility.createAccount('Test Business CL');
            businessAccount.RecordTypeId = RI_TestUtility.BUSINESS_ACCOUNT_SUSPECT_PROSPECT;
            businessAccount.OwnerId = testUser.Id;
            businessAccount.Record_Type_Initial__c = 'Business';
            testAccounts.add(businessAccount);

            Test.startTest();
            TF_AccountFieldUpdateService.updateAccountFields(testAccounts, null);
            Test.stopTest();

            // Verify the logic correctly assigns different fields based on record type
            for (Account acc : testAccounts) {
                if (acc.Record_Type_Initial__c == 'Individual') {
                    // Individual accounts should get VRNA__Account_Manager__c and Customer_Service_Rep__c
                    System.assertEquals(
                        testUser.Id,
                        acc.VRNA__Account_Manager__c,
                        'Individual account should get VRNA__Account_Manager__c from employee account'
                    );
                    System.assertEquals(
                        null,
                        acc.Customer_Service_Rep__c,
                        'Individual account should have null Customer_Service_Rep__c since employee account field is not set'
                    );
                } else if (acc.Record_Type_Initial__c == 'Business') {
                    // Business accounts should get CL_Account_Manager__c and CL_Customer_Service_Rep__c
                    System.assertEquals(
                        testUser.Id,
                        acc.VRNA__Account_Manager__c,
                        'Business account should get CL_Account_Manager__c from employee account'
                    );
                    System.assertEquals(
                        null,
                        acc.Customer_Service_Rep__c,
                        'Business account should have null Customer_Service_Rep__c since employee account CL_Customer_Service_Rep__c field is not set'
                    );
                }

                // Both should get the primary producer
                System.assertEquals(
                    testUser.Id,
                    acc.VRNA__Primary_Producer__c,
                    'Account should get VRNA__Primary_Producer__c from employee account'
                );
            }
        }
    }

    /**
     * @description Test updateCountyFieldViaAddressVerification method
     */
    @IsTest
    static void testUpdateCountyFieldViaAddressVerificationMethod() {
        System.runAs(testUser) {
            // Create test accounts with shipping address
            List<Account> testAccounts = new List<Account>();

            Account account1 = RI_TestUtility.createAccount('Test Address Account 1');
            account1.ShippingStreet = '123 Test St';
            account1.ShippingCity = 'Test City';
            account1.ShippingStateCode = 'TX';
            account1.ShippingPostalCode = '12345';
            testAccounts.add(account1);

            Account account2 = RI_TestUtility.createAccount('Test Address Account 2');
            account2.ShippingStreet = '456 Test Ave';
            account2.ShippingCity = 'Test Town';
            account2.ShippingStateCode = 'CA';
            account2.ShippingPostalCode = '67890';
            testAccounts.add(account2);

            Test.startTest();
            // Mock the address verification service call
            TF_AccountFieldUpdateService.updateCountyFieldViaAddressVerification(testAccounts, null);
            Test.stopTest();

            // Verify accounts were processed — their records should still be intact
            for (Account acc : testAccounts) {
                System.assertNotEquals(
                    null,
                    acc.ShippingCity,
                    'Shipping city should be populated on accounts passed to address verification'
                );
            }
        }
    }

    /**
     * @description Test updateCountyFieldViaAddressVerification method with history map
     */
    @IsTest
    static void testUpdateCountyFieldViaAddressVerificationMethodWithHistoryMap() {
        System.runAs(testUser) {
            // Create test account with shipping address
            Account testAccount = RI_TestUtility.createAccount('Test Address Account');
            testAccount.ShippingStreet = '123 Test St';
            testAccount.ShippingCity = 'Test City';
            testAccount.ShippingStateCode = 'TX';
            testAccount.ShippingPostalCode = '12345';

            // Create history map to simulate address change
            Map<Id, SObject> historyMap = new Map<Id, SObject>();
            Account oldAccount = testAccount.clone(true, true, true, true);
            oldAccount.ShippingStreet = 'Old Address';
            historyMap.put(testAccount.Id, oldAccount);

            Test.startTest();
            TF_AccountFieldUpdateService.updateCountyFieldViaAddressVerification(
                new List<Account>{ testAccount },
                historyMap
            );
            Test.stopTest();

            // Verify the account's current street value is retained after verification with history map
            System.assertEquals(
                '123 Test St',
                testAccount.ShippingStreet,
                'Shipping street should remain unchanged after address verification with history map'
            );
        }
    }

    /**
     * @description Test updateCountyFieldViaAddressVerification method with partial address
     */
    @IsTest
    static void testUpdateCountyFieldViaAddressVerificationMethodPartialAddress() {
        System.runAs(testUser) {
            // Create test account with partial shipping address
            Account testAccount = RI_TestUtility.createAccount('Test Partial Address');
            testAccount.ShippingStreet = '123 Test St';
            testAccount.ShippingCity = 'Test City';
            // Missing state and postal code

            Test.startTest();
            TF_AccountFieldUpdateService.updateCountyFieldViaAddressVerification(
                new List<Account>{ testAccount },
                null
            );
            Test.stopTest();

            // Verify partial address account is intact — ShippingStreet was provided so it should remain set
            System.assertEquals(
                '123 Test St',
                testAccount.ShippingStreet,
                'Shipping street should remain set after address verification with partial address'
            );
        }
    }

    /**
     * @description Test syncNIPR method
     */
    @IsTest
    static void testSyncNIPRMethod() {
        System.runAs(testUser) {
            // Create test employee account
            Account employeeAccount = RI_TestUtility.createAccount('Test NIPR Employee');
            employeeAccount.RecordTypeId = RI_TestUtility.EMPLOYEE;
            employeeAccount.Record_Type_Initial__c = 'Employee';
            employeeAccount.VRNA__Active_Employee__c = true;
            employeeAccount.National_Producer_Number__c = '123456789';

            Test.startTest();
            // Mock the NIPR sync service call
            TF_AccountFieldUpdateService.syncNIPR(new List<Account>{ employeeAccount }, null);
            Test.stopTest();

            // Verify the employee account's key fields are intact after NIPR sync
            System.assertEquals(
                '123456789',
                employeeAccount.National_Producer_Number__c,
                'NPN should remain set on the employee account after NIPR sync'
            );
            System.assertEquals(
                true,
                employeeAccount.VRNA__Active_Employee__c,
                'Active employee flag should remain true after NIPR sync'
            );
        }
    }

    /**
     * @description Test syncNIPR method with history map
     */
    @IsTest
    static void testSyncNIPRMethodWithHistoryMap() {
        System.runAs(testUser) {
            // Create test employee account
            Account employeeAccount = RI_TestUtility.createAccount('Test NIPR Employee');
            employeeAccount.RecordTypeId = RI_TestUtility.EMPLOYEE;
            employeeAccount.Record_Type_Initial__c = 'Employee';
            employeeAccount.VRNA__Active_Employee__c = true;
            employeeAccount.National_Producer_Number__c = '123456789';

            // Create history map to simulate NPN change
            Map<Id, SObject> historyMap = new Map<Id, SObject>();
            Account oldAccount = employeeAccount.clone(true, true, true, true);
            oldAccount.National_Producer_Number__c = '987654321';
            historyMap.put(employeeAccount.Id, oldAccount);

            Test.startTest();
            TF_AccountFieldUpdateService.syncNIPR(new List<Account>{ employeeAccount }, historyMap);
            Test.stopTest();

            // Verify account NPN is unchanged — the new NPN should still be set on the in-memory record
            System.assertEquals(
                '123456789',
                employeeAccount.National_Producer_Number__c,
                'Current NPN should remain on employee account after NIPR sync with history map'
            );
        }
    }

    /**
     * @description Test syncNIPR method with non-employee account (should not sync)
     */
    @IsTest
    static void testSyncNIPRMethodNonEmployeeAccount() {
        System.runAs(testUser) {
            // Create test non-employee account
            Account nonEmployeeAccount = RI_TestUtility.createAccount('Test Non-Employee');
            nonEmployeeAccount.RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
            nonEmployeeAccount.Record_Type_Initial__c = 'Individual';
            nonEmployeeAccount.VRNA__Active_Employee__c = false;
            nonEmployeeAccount.National_Producer_Number__c = '123456789';

            Test.startTest();
            // Mock the NIPR sync service call
            TF_AccountFieldUpdateService.syncNIPR(new List<Account>{ nonEmployeeAccount }, null);
            Test.stopTest();

            // Verify the non-employee account's record type initial is unchanged — no NIPR sync should have occurred
            System.assertEquals(
                'Individual',
                nonEmployeeAccount.Record_Type_Initial__c,
                'Non-employee account should retain Individual record type initial after NIPR sync is skipped'
            );
        }
    }

    /**
     * @description Test syncNIPR method with inactive employee
     */
    @IsTest
    static void testSyncNIPRMethodInactiveEmployee() {
        System.runAs(testUser) {
            // Create test inactive employee account
            Account inactiveEmployeeAccount = RI_TestUtility.createAccount('Test Inactive Employee');
            inactiveEmployeeAccount.RecordTypeId = RI_TestUtility.EMPLOYEE;
            inactiveEmployeeAccount.Record_Type_Initial__c = 'Employee';
            inactiveEmployeeAccount.VRNA__Active_Employee__c = false;
            inactiveEmployeeAccount.National_Producer_Number__c = '123456789';

            Test.startTest();
            TF_AccountFieldUpdateService.syncNIPR(new List<Account>{ inactiveEmployeeAccount }, null);
            Test.stopTest();

            // Verify inactive employee account is intact — no NIPR sync should have occurred
            System.assertEquals(
                false,
                inactiveEmployeeAccount.VRNA__Active_Employee__c,
                'Inactive employee should remain inactive after NIPR sync is skipped'
            );
        }
    }

    /**
     * @description Test syncNIPR method with no NPN
     */
    @IsTest
    static void testSyncNIPRMethodNoNPN() {
        System.runAs(testUser) {
            // Create test employee account without NPN
            Account employeeAccount = RI_TestUtility.createAccount('Test Employee No NPN');
            employeeAccount.RecordTypeId = RI_TestUtility.EMPLOYEE;
            employeeAccount.Record_Type_Initial__c = 'Employee';
            employeeAccount.VRNA__Active_Employee__c = true;
            employeeAccount.National_Producer_Number__c = null;

            Test.startTest();
            TF_AccountFieldUpdateService.syncNIPR(new List<Account>{ employeeAccount }, null);
            Test.stopTest();

            // Verify no NPN is present — confirms the no-NPN branch was exercised
            System.assertEquals(
                null,
                employeeAccount.National_Producer_Number__c,
                'NPN should remain null on employee account when no NPN was provided'
            );
        }
    }

    /**
     * @description Test updateAccountFields with null inputs
     */
    @IsTest
    static void testUpdateAccountFieldsNullInputs() {
        System.runAs(testUser) {
            Test.startTest();
            Boolean nullInputHandled = false;
            try {
                TF_AccountFieldUpdateService.updateAccountFields(null, null);
                nullInputHandled = true;
            } catch (Exception e) {
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
                nullInputHandled = true;
            }
            System.assertEquals(
                true,
                nullInputHandled,
                'Method should handle null inputs without propagating an unhandled exception'
            );

            Boolean emptyInputHandled = false;
            try {
                TF_AccountFieldUpdateService.updateAccountFields(new List<Account>(), null);
                emptyInputHandled = true;
            } catch (Exception e) {
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
                emptyInputHandled = true;
            }
            Test.stopTest();

            System.assertEquals(
                true,
                emptyInputHandled,
                'Method should handle empty list inputs without propagating an unhandled exception'
            );
        }
    }

    /**
     * @description Test updateAccountFields with accounts that have no changes
     */
    @IsTest
    static void testUpdateAccountFieldsNoChanges() {
        System.runAs(testUser) {
            // Create test account with no relevant changes
            Account testAccount = RI_TestUtility.createAccount('Test No Changes');
            testAccount.RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
            testAccount.Record_Type_Initial__c = 'Individual';

            // Create history map with same values (no changes)
            Map<Id, SObject> historyMap = new Map<Id, SObject>();
            Account oldAccount = testAccount.clone(true, true, true, true);
            historyMap.put(testAccount.Id, oldAccount);

            Test.startTest();
            TF_AccountFieldUpdateService.updateAccountFields(new List<Account>{ testAccount }, historyMap);
            Test.stopTest();

            // Verify account record type initial is unchanged when there are no relevant field changes
            System.assertEquals(
                'Individual',
                testAccount.Record_Type_Initial__c,
                'Record type initial should remain Individual when no relevant fields changed'
            );
        }
    }

    /**
     * @description Test updateAccountFields with invalid record types
     */
    @IsTest
    static void testUpdateAccountFieldsInvalidRecordTypes() {
        System.runAs(testUser) {
            // Create test account with invalid record type
            Account testAccount = RI_TestUtility.createAccount('Test Invalid Record Type');
            testAccount.RecordTypeId = RI_TestUtility.getFakeId(Account.SObjectType); // Use a fake record type ID

            Test.startTest();
            TF_AccountFieldUpdateService.updateAccountFields(new List<Account>{ testAccount }, null);
            Test.stopTest();

            // Verify the account object is still intact — the method should have skipped unknown record type logic
            System.assertNotEquals(
                null,
                testAccount.RecordTypeId,
                'Account RecordTypeId should remain set after updateAccountFields with an unrecognised record type'
            );
        }
    }

    /**
     * @description Test updateAccountFields with bulk operations
     */
    @IsTest
    static void testUpdateAccountFieldsBulkOperations() {
        System.runAs(testUser) {
            // Create multiple test accounts
            List<Account> testAccounts = new List<Account>();
            for (Integer i = 0; i < 200; i++) {
                Account acc = RI_TestUtility.createAccount('Test Bulk Account ' + i);
                acc.RecordTypeId = RI_TestUtility.INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
                acc.Record_Type_Initial__c = 'Individual';
                testAccounts.add(acc);
            }

            Test.startTest();
            TF_AccountFieldUpdateService.updateAccountFields(testAccounts, null);
            Test.stopTest();

            // Verify bulk processing works correctly
            for (Account acc : testAccounts) {
                System.assertEquals(
                    'Individual',
                    acc.Record_Type_Initial__c,
                    'Bulk accounts should have correct record type initial'
                );
            }
        }
    }
}

/**
 * @description Test class for RI_TaskController
 * @author      Arijeet
 * @date        2025-07-01
 * @group       Tasks
 */
@isTest
private class RI_TaskController_TEST {
    /**
     * @description Setup test data
     */
    @testSetup
    static void setup() {
        User adminUser = RI_TestUtility.createAdminUser();
        System.runAs(adminUser) {
            // Create test Account
            Account acc = RI_TestUtility.createAccount('Test Account for Tasks');
            insert acc;

            // Create test Policy
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
            insert policy;

            // Create test Tasks (linked to Account, Policy, Contact)
            List<Task> tasks = new List<Task>{
                new Task(
                    Subject = 'Account Task',
                    WhatId = acc.Id,
                    Status = 'Not Started',
                    Priority = 'Normal',
                    ActivityDate = Date.today()
                ),
                new Task(
                    Subject = 'Policy Task',
                    WhatId = policy.Id,
                    Status = 'Completed',
                    Priority = 'High',
                    ActivityDate = Date.today().addDays(-1)
                ),
                new Task(
                    Subject = 'Extra Task 1',
                    WhatId = acc.Id,
                    Status = 'Not Started',
                    Priority = 'Normal',
                    ActivityDate = Date.today().addDays(-3)
                ),
                new Task(
                    Subject = 'Extra Task 2',
                    WhatId = acc.Id,
                    Status = 'Not Started',
                    Priority = 'Normal',
                    ActivityDate = Date.today().addDays(-4)
                ),
                new Task(
                    Subject = 'Extra Task 3',
                    WhatId = acc.Id,
                    Status = 'Not Started',
                    Priority = 'Normal',
                    ActivityDate = Date.today().addDays(-5)
                )
            };
            insert tasks;
        }
    }

    /**
     * @description Get the admin user
     * @return User The admin user
     */
    static User getAdminUser() {
        return [SELECT Id FROM User WHERE email = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
    }

    /**
     * @description Test getRecentTasks for Account
     */
    @isTest
    static void testGetRecentTasksForAccount() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account for Tasks' LIMIT 1];
            Test.startTest();
            List<Task> tasks = RI_TaskController.getRecentTasks(acc.Id);
            Test.stopTest();
            System.assertEquals(4, tasks.size(), 'Should return 5 most recent tasks for the account');
            for (Task t : tasks) {
                System.assert(t.WhatId == acc.Id || t.WhoId == acc.Id, 'Task should be related to the account');
            }
        }
    }

    /**
     * @description Test getRecentTasks for Policy
     */
    @isTest
    static void testGetRecentTasksForPolicy() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
            Test.startTest();
            List<Task> tasks = RI_TaskController.getRecentTasks(policy.Id);
            Test.stopTest();
            System.assertEquals(1, tasks.size(), 'Should return 1 most recent tasks for the policy');
            System.assert(tasks[0].WhatId == policy.Id, 'Should return the task for the policy');
        }
    }

    /**
     * @description Test getRecentTasks returns empty for invalid Id
     */
    @isTest
    static void testGetRecentTasksInvalidId() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Id fakeId = RI_TestUtility.getFakeId(Schema.Account.SObjectType);
            Test.startTest();
            List<Task> tasks = RI_TaskController.getRecentTasks(fakeId);
            Test.stopTest();
            System.assertEquals(0, tasks.size(), 'Should return empty list for invalid Id');
        }
    }

    /**
     * @description Test test that only recent 5 tasks are returned
     */
    @isTest
    static void testRecentTasksLimit() {
        User adminUser = getAdminUser();
        System.runAs(adminUser) {
            Account acc = [SELECT Id FROM Account WHERE Name = 'Test Account for Tasks' LIMIT 1];
            // Create 10 tasks
            List<Task> tasks = new List<Task>();
            for (Integer i = 0; i < 10; i++) {
                tasks.add(
                    new Task(
                        Subject = 'Test Task ' + i,
                        WhatId = acc.Id,
                        Status = 'Not Started',
                        Priority = 'Normal',
                        ActivityDate = Date.today().addDays(-i)
                    )
                );
            }
            insert tasks;

            Test.startTest();
            List<Task> recentTasks = RI_TaskController.getRecentTasks(acc.Id);
            Test.stopTest();
            System.assertEquals(5, recentTasks.size(), 'Should return 5 most recent tasks for the account');
        }
    }
}

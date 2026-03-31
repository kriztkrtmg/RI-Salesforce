/**
 * @description Test class for RI_TaskSelector.
 *              Covers getTaskById with positive, not-found, and mocked-data scenarios.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_TaskSelector_TEST {
    @TestSetup
    static void setup() {
        Account account = RI_TestUtility.createAccount('Task Test Account');
        insert account;

        Task t = new Task(
            WhatId = account.Id,
            Subject = 'Test Task',
            Status = 'Open',
            ActivityDate = Date.today().addDays(7)
        );
        insert t;
    }

    @isTest
    static void testGetTaskByIdPositive() {
        Task task = [SELECT Id FROM Task WHERE Subject = 'Test Task' LIMIT 1];

        Test.startTest();
        List<Task> result = RI_TaskSelector.getTaskById(task.Id);
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 task by Id');
        System.assertEquals(task.Id, result[0].Id, 'Task Id mismatch');
    }

    @isTest
    static void testGetTaskByIdNotFound() {
        RI_TaskSelector.mockedData = new List<Task>();

        Test.startTest();
        List<Task> result = RI_TaskSelector.getTaskById(RI_TestUtility.getFakeId(Task.SObjectType));
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Expected 0 tasks for fake Id');
    }

    @isTest
    static void testGetTaskByIdWithMockedData() {
        Task mockTask = new Task(Subject = 'Mocked Task', Status = 'Open');
        RI_TaskSelector.mockedData = new List<Task>{ mockTask };

        Test.startTest();
        List<Task> result = RI_TaskSelector.getTaskById(RI_TestUtility.getFakeId(Task.SObjectType));
        Test.stopTest();

        System.assertEquals(1, result.size(), 'Expected 1 mocked task');
        System.assertEquals('Mocked Task', result[0].Subject, 'Task subject mismatch');
    }

    @isTest
    static void testGetTaskByIdBulkViaMock() {
        List<Task> mockTasks = new List<Task>();
        for (Integer i = 0; i < 200; i++) {
            mockTasks.add(new Task(Subject = 'Task ' + i, Status = 'Open'));
        }
        RI_TaskSelector.mockedData = mockTasks;

        Test.startTest();
        List<Task> result = RI_TaskSelector.getTaskById(RI_TestUtility.getFakeId(Task.SObjectType));
        Test.stopTest();

        System.assertEquals(200, result.size(), 'Expected 200 mocked tasks');
        System.assert(
            Limits.getQueries() < 100,
            'Governor limit: queries should stay below 100, got ' + Limits.getQueries()
        );
    }
}

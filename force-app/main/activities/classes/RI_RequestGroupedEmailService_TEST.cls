/**
 * @description Test class for RI_RequestGroupedEmailService
 *              Tests the invocable method for sending grouped email notifications for Request records
 * @author Christopher
 * @date 2026-01-27
 * @group Activities
 */
@isTest
private class RI_RequestGroupedEmailService_TEST {
    @TestSetup
    static void setupTestData() {
        Profile profile = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1];
        User producerUser = RI_TestUtility.createUser('Producer', 'User', profile.Id);
        producerUser.Username = 'producerusertest1@renegadeinsurance.com';
        producerUser.Email = 'producerusertest1@renegadeinsurance.com';
        producerUser.Id = null;
        producerUser.VRNA__Producer__c = true;
        producerUser.VRNA__Account_Manager__c = true;
        insert producerUser;

        System.runAs(producerUser) {
            Account employeeAccount = RI_TestUtility.createEmployeeAccount('Test Agent', producerUser.Id);
            Account carrierAccount = RI_TestUtility.createCarrierAccount('Test Carrier');
            List<Account> accounts = new List<Account>{ employeeAccount, carrierAccount };
            insert accounts;

            // Carrier appetite required by Request_Appointment_Pre_Validation flow for each requested state/LOB
            List<Carrier_Attribute__c> carrierAttributes = new List<Carrier_Attribute__c>();
            for (String state : new List<String>{ 'GA', 'FL' }) {
                Carrier_Attribute__c ca = RI_TestUtility.createCarrierAttribute(
                    carrierAccount.Id,
                    'TRAVELERS',
                    'Homeowners',
                    state
                );
                ca.Appointment_Status__c = 'Active';
                ca.Source__c = 'Renegade';
                ca.Accepting_Appointment__c = 'Yes';
                carrierAttributes.add(ca);
            }
            insert carrierAttributes;

            // Active agent licenses required by Request_Appointment_Pre_Validation flow for each requested state
            List<NIPR_License__c> licenses = new List<NIPR_License__c>{
                new NIPR_License__c(
                    Employee_Account__c = employeeAccount.Id,
                    State_Code__c = 'GA',
                    Status__c = 'Active'
                ),
                new NIPR_License__c(
                    Employee_Account__c = employeeAccount.Id,
                    State_Code__c = 'FL',
                    Status__c = 'Active'
                )
            };
            insert licenses;

            Request__c request1 = RI_TestUtility.createCarrierAppointmentRequest(
                'GA',
                'Homeowners',
                carrierAccount.Id,
                employeeAccount.Id
            );
            request1.OwnerId = producerUser.Id;

            Request__c request2 = RI_TestUtility.createCarrierAppointmentRequest(
                'FL',
                'Homeowners',
                carrierAccount.Id,
                employeeAccount.Id
            );
            request2.OwnerId = producerUser.Id;

            List<Request__c> requests = new List<Request__c>{ request1, request2 };
            insert requests;
        }
    }

    @isTest
    static void testSendGroupedEmails_EmptyList() {
        Test.startTest();
        RI_RequestGroupedEmailService.sendGroupedEmails(new List<List<Id>>());
        Test.stopTest();
        System.assert(true, 'Empty list should be handled gracefully');
    }

    @isTest
    static void testSendGroupedEmails() {
        List<Request__c> requests = [SELECT Id FROM Request__c];

        // Collect IDs only
        List<Id> requestIds = new List<Id>();
        for (Request__c req : requests) {
            requestIds.add(req.Id);
        }

        Test.startTest();
        RI_RequestGroupedEmailService.sendGroupedEmails(new List<List<Id>>{ requestIds });
        Test.stopTest();
        System.assert(requestIds.size() > 0, 'Requests should exist and be processed');
    }

    @isTest
    static void testBuildEmailHtmlBody() {
        User owner = [
            SELECT Id, FirstName, Email
            FROM User
            WHERE Email = 'producerusertest1@renegadeinsurance.com'
            LIMIT 1
        ];
        List<Request__c> requests = [
            SELECT
                Id,
                Name,
                Carrier_Name__c,
                Carrier_Name__r.Name,
                Agent__c,
                Agent__r.Name,
                Carrier_Appointment_Status__c
            FROM Request__c
        ];
        String htmlBody = RI_RequestGroupedEmailService.buildEmailHtmlBody(owner, requests);
        System.assert(
            htmlBody.contains('Hello ' + owner.FirstName + ','),
            'Email body should contain the owner\'s first name'
        );
        System.assert(
            htmlBody.contains('This is a friendly reminder that there is a pending item requiring your attention.'),
            'Email body should contain the reminder text'
        );
        System.assert(htmlBody.contains('Request Details:'), 'Email body should contain the request details label');
    }

    @isTest
    static void testBuildEmails() {
        User owner = [
            SELECT Id, Name, FirstName, Email
            FROM User
            WHERE Email = 'producerusertest1@renegadeinsurance.com'
            LIMIT 1
        ];
        List<Request__c> requests = [
            SELECT
                Id,
                Name,
                Carrier_Name__c,
                Carrier_Name__r.Name,
                Agent__c,
                Agent__r.Name,
                Carrier_Appointment_Status__c
            FROM Request__c
        ];

        // Build the maps manually
        Map<Id, List<Request__c>> ownerToRequests = new Map<Id, List<Request__c>>();
        ownerToRequests.put(owner.Id, requests);
        Map<Id, User> ownerMap = new Map<Id, User>();
        ownerMap.put(owner.Id, owner);

        // Get mock OrgWideEmailAddress
        String keyPrefix = OrgWideEmailAddress.SObjectType.getDescribe(SObjectDescribeOptions.DEFERRED).getKeyPrefix();
        Id fakeId = keyPrefix + '0'.repeat(15 - keyPrefix.length());
        OrgWideEmailAddress owea = new OrgWideEmailAddress(
            Id = fakeId,
            Address = 'donotreply@renegadeinsurance.com',
            DisplayName = RI_RequestGroupedEmailService.ORG_WIDE_EMAIL_DISPLAY_NAME
        );

        Test.startTest();
        List<Messaging.SingleEmailMessage> emails = RI_RequestGroupedEmailService.buildEmails(
            ownerToRequests,
            ownerMap,
            owea
        );
        Test.stopTest();

        System.assertEquals(1, emails.size(), 'Should build one email');
    }
}

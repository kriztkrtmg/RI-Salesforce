@isTest
private class RI_ServiceRequestHandlerFactory_TEST {
    @testSetup
    static void setupTestData() {
        RI_TestUtility.createAdminUser();
    }

    private static User getTestUser() {
        return [SELECT Id FROM User WHERE IsActive = TRUE LIMIT 1];
    }

    @isTest
    static void testCancellationHandler() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
                'Cancellation',
                'Insured Request'
            );
            System.assert(handler instanceof RI_CancellationPolicyHandler, 'Should return Cancellation handler');
        }
    }

    @isTest
    static void testCancellationDefaultHandler() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
                'Cancellation',
                'Cancel Policy'
            );
            System.assert(handler instanceof RI_DefaultServiceRequestHandler, 'Should return default handler');
        }
    }

    @isTest
    static void testAddVehicleHandler() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
                'Add / Remove Vehicles',
                'Add Vehicle'
            );
            System.assert(handler instanceof RI_AddVehicleHandler, 'Should return Add Vehicle handler');
        }
    }

    @isTest
    static void testRemoveVehicleHandler() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
                'Add / Remove Vehicles',
                'Remove Vehicle'
            );
            System.assert(handler instanceof RI_RemoveVehicleHandler, 'Should return Remove Vehicle handler');
        }
    }

    @isTest
    static void testAddDriverHandler() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
                'Add / Remove Drivers',
                'Add Driver'
            );
            System.assert(handler instanceof RI_AddDriverHandler, 'Should return Add Driver handler');
        }
    }

    @isTest
    static void testRemoveDriverHandler() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
                'Add / Remove Drivers',
                'Remove Driver'
            );
            System.assert(handler instanceof RI_RemoveDriverHandler, 'Should return Remove Driver handler');
        }
    }

    @isTest
    static void testDefaultHandlerForUnknownDriverSubType() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
                'Add / Remove Drivers',
                'Unknown'
            );
            System.assert(handler instanceof RI_DefaultServiceRequestHandler, 'Should return default handler');
        }
    }

    @isTest
    static void testDefaultHandlerForUnknownVehicleSubType() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
                'Add / Remove Vehicles',
                'Unknown'
            );
            System.assert(handler instanceof RI_DefaultServiceRequestHandler, 'Should return default handler');
        }
    }

    @isTest
    static void testDefaultHandlerForUnknownServiceType() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
                'Unknown Type',
                'Add Driver'
            );
            System.assert(handler instanceof RI_DefaultServiceRequestHandler, 'Should return default handler');
        }
    }

    @isTest
    static void testReviewRenewalDefaultHandler() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
                'Renewals Related',
                'Renewal Review'
            );
            System.assert(handler instanceof RI_DefaultServiceRequestHandler, 'Should return default handler');
        }
    }

    @isTest
    static void testScheduledCallHandler() {
        User testUser = getTestUser();
        System.runAs(testUser) {
            RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
                'Scheduled a Call',
                'Scheduled Call'
            );
            System.assert(handler instanceof RI_ScheduledCallRequestHandler, 'Should return Scheduled Call handler');
        }
    }
}

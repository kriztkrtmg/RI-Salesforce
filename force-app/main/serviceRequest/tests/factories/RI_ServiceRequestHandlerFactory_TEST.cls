@isTest
private class RI_ServiceRequestHandlerFactory_TEST {
    @isTest
    static void testCancellationHandler() {
        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            'Cancellation',
            'Insured Request'
        );
        System.assert(handler instanceof RI_CancellationPolicyHandler, 'Should return Cancellation handler');
    }

    @isTest
    static void testCancellationDefaultHandler() {
        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            'Cancellation',
            'Cancel Policy'
        );
        System.assert(handler instanceof RI_DefaultServiceRequestHandler, 'Should return default handler');
    }

    @isTest
    static void testAddVehicleHandler() {
        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            'Add / Remove Vehicles',
            'Add Vehicle'
        );
        System.assert(handler instanceof RI_AddVehicleHandler, 'Should return Add Vehicle handler');
    }

    @isTest
    static void testRemoveVehicleHandler() {
        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            'Add / Remove Vehicles',
            'Remove Vehicle'
        );
        System.assert(handler instanceof RI_RemoveVehicleHandler, 'Should return Remove Vehicle handler');
    }

    @isTest
    static void testAddDriverHandler() {
        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            'Add / Remove Drivers',
            'Add Driver'
        );
        System.assert(handler instanceof RI_AddDriverHandler, 'Should return Add Driver handler');
    }

    @isTest
    static void testRemoveDriverHandler() {
        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            'Add / Remove Drivers',
            'Remove Driver'
        );
        System.assert(handler instanceof RI_RemoveDriverHandler, 'Should return Remove Driver handler');
    }

    @isTest
    static void testDefaultHandlerForUnknownDriverSubType() {
        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            'Add / Remove Drivers',
            'Unknown'
        );
        System.assert(handler instanceof RI_DefaultServiceRequestHandler, 'Should return default handler');
    }

    @isTest
    static void testDefaultHandlerForUnknownVehicleSubType() {
        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            'Add / Remove Vehicles',
            'Unknown'
        );
        System.assert(handler instanceof RI_DefaultServiceRequestHandler, 'Should return default handler');
    }

    @isTest
    static void testDefaultHandlerForUnknownServiceType() {
        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler('Unknown Type', 'Add Driver');
        System.assert(handler instanceof RI_DefaultServiceRequestHandler, 'Should return default handler');
    }

    @isTest
    static void testReviewRenewalDefaultHandler() {
        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(
            'Renewals Related',
            'Renewal Review'
        );
        System.assert(handler instanceof RI_DefaultServiceRequestHandler, 'Should return default handler');
    }
}

@isTest
public class RI_AppointmentRequestDataController_TEST {
    
    @isTest
    static void testGetRelatedTasksEventsAndFiles() {
        Request__c request = RI_TestUtility.createRequest('TESTCODE', 'Independent Code', 'AL');
        insert request;
        
        Appointment__c appointment = RI_TestUtility.createAppointment('TESTCODE', 'Independent Code', 'AL');
        insert appointment;
        
        appointment.Request__c = request.Id;
        update appointment;
        
        Task task = RI_TestUtility.createTask(request.Id);
        insert task;

        Event event = RI_TestUtility.createEvent(request.Id);
        insert event;

        ContentDocumentLink file = RI_TestUtility.createFile(request.Id);
        insert file;
        
        // Step 2: Execute the method being tested
        Test.startTest();
        Map<String, List<SObject>> result = RI_AppointmentRequestDataController.getRelatedTasksEventsAndFiles(appointment.Id);
        Test.stopTest();
        
        System.assertNotEquals(null, result, 'The result map should not be null.');
        System.assert(result.containsKey('Tasks'), 'The result should contain tasks.');
        System.assert(result.containsKey('Events'), 'The result should contain events.');
        System.assert(result.containsKey('Files'), 'The result should contain files.');

        // Validate the number of related tasks
        List<Task> tasks = (List<Task>) result.get('Tasks');
        System.assertEquals(1, tasks.size(), 'There should be 1 related tasks.');
        
        // Validate the number of related events
        List<Event> events = (List<Event>) result.get('Events');
        System.assertEquals(1, events.size(), 'There should be 1 related events.');
        
        // Validate the number of related files
        List<ContentDocumentLink> files = (List<ContentDocumentLink>) result.get('Files');
        System.assertEquals(1, files.size(), 'There should be 1 related file.');

    }
    
    @isTest
    static void testNoRelatedRequest() {
        // Step 1: Setup test data with no related request
        Appointment__c appointment = RI_TestUtility.createAppointment('TESTCODE', 'Independent Code', 'AL');
        insert appointment;

        // Step 2: Execute the method being tested
        Test.startTest();
        Map<String, List<SObject>> result = RI_AppointmentRequestDataController.getRelatedTasksEventsAndFiles(appointment.Id);
        Test.stopTest();

        // Step 3: Validate the results
        System.assertEquals(0, result.size(), 'The result map should be empty when no related Request is found.');
    }
    
    @isTest
    static void testEmptyAppointment() {
        // Step 1: Execute the method being tested with an invalid appointment Id
        Test.startTest();
        Map<String, List<SObject>> result = RI_AppointmentRequestDataController.getRelatedTasksEventsAndFiles('invalidId');
        Test.stopTest();

        // Step 2: Validate the results
        System.assertEquals(0, result.size(), 'The result map should be empty for an invalid appointment Id.');
    }

}
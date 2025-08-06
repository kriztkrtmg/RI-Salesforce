public class RI_EmailToRequestHandler implements Messaging.InboundEmailHandler {
    public Messaging.InboundEmailResult handleInboundEmail(Messaging.InboundEmail email, Messaging.InboundEnvelope envelope) {
        Messaging.InboundEmailResult result = new Messaging.InboundEmailResult();

        try {
            // Create a new Request record
            Request__c newRequest = new Request__c();

            // Debugging the incoming email subject
            System.debug('Incoming Email Subject: ' + email.subject); // Log incoming subject for troubleshooting

            // Set the fields based on the email data
            newRequest.Subject__c = email.subject;  // Map email subject to Subject__c field

            // Debugging after setting the subject
            System.debug('Request Subject__c: ' + newRequest.Subject__c); // Log to check the field assignment

            newRequest.Request_Details__c = email.plainTextBody != null ? email.plainTextBody : email.htmlBody;

            // Set default Request_Type__c and Priority__c values
            newRequest.Request_Type__c = 'General Issue/Request';
            newRequest.Priority__c = 'Medium';

            // Insert the new Request record into Salesforce
            insert newRequest;

            // Log the record creation
            System.debug('New Request created with ID: ' + newRequest.Id);
            System.debug('Request Details: ' + newRequest.Request_Details__c);
            

            Logger.info(JSON.serialize(email));
            Logger.saveLog();


            // Mark the result as success
            result.success = true;
        } catch (Exception e) {
            result.success = false;
            result.message = 'Error: ' + e.getMessage();  // Log the error message
        }

        return result;  // Return the result of the email processing
    }
}
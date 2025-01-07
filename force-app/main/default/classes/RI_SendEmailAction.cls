public class RI_SendEmailAction {
    @InvocableMethod(label='Send Email')
    public static void sendSingleEmail (List<EmailRequest> emailRequests) {
       	List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();

        for (EmailRequest request : emailRequests) {
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            
            if (request.subject != null) email.setSubject(request.subject);
            if (request.body != null) email.setHtmlBody(request.body);
            if (request.toAddress !=null) email.setToAddresses(new List<String>{request.toAddress});
            if (String.isNotBlank(request.replyTo)) email.setReplyTo(request.replyTo);
            if (request.senderDisplayName != null) email.setSenderDisplayName(request.senderDisplayName);
            if (request.ccAddresses != null) email.setCcAddresses(request.ccAddresses);
            if (request.bccAddresses != null) email.setBccAddresses(request.bccAddresses);
            if (request.templateId != null) email.setTemplateId(request.templateId);
            if (request.targetObjectId != null) email.setTargetObjectId(request.targetObjectId);
            if (request.whatId != null) email.setWhatId(request.whatId);
            email.setSaveAsActivity(request.logEmailOnSend == true);

            if(request.senderType == 'OrgWideEmailAddress') {
                List<OrgWideEmailAddress> owea = [SELECT Id FROM OrgWideEmailAddress WHERE Address = :request.fromAddress LIMIT 1];
                if (null != owea && !owea.isEmpty()) email.setOrgWideEmailAddressId(owea[0].Id);
            }

            emailsToSend.add(email);
       }
        if (!emailsToSend.isEmpty()) {
            Messaging.sendEmail(emailsToSend);
        }
    }

    public class EmailRequest {
        @InvocableVariable(label='Sender email address')
        public String fromAddress;

        @InvocableVariable(label='Recipient email address')
        public String toAddress;
        
        @InvocableVariable(label='CC Recipient Address List')
        public List<String> ccAddresses;
        
        @InvocableVariable(label='BCC Recipient Address List')
        public List<String> bccAddresses;
        
        @InvocableVariable( label='Subject')
        public String subject;
        
        @InvocableVariable(label='Body')
        public String body;
        
        @InvocableVariable(label='Reply-To email address')
        public String replyTo;
        
        @InvocableVariable(label='Sender display name')
        public String senderDisplayName;
        
		@InvocableVariable(label='Sender Type' description='Optional. The type of sender who the email is sent from. Valid values are CurrentUser, DefaultWorkflowUser, OrgWideEmailAddress. The default value is CurrentUser.')
        public String senderType;
       
        @InvocableVariable(label='Email Template ID')
        public Id templateId;
        
        @InvocableVariable(label='Recipient ID')
        public Id targetObjectId;
        
        @InvocableVariable(label='Related Record ID')
        public Id whatId;
        
        @InvocableVariable(label='Log Email on Send')
        public Boolean logEmailOnSend;
    }
}
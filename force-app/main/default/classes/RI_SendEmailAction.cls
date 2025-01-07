@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_SendEmailAction {

  @InvocableMethod(label='Send Email')
  public static void sendEmail (List<EmailRequest> emailRequests) {
      List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
      Map<String, Id> oweaEmailIdMap = getOrgWideEmailAddressIdMap(emailRequests);

      for (EmailRequest request : emailRequests) {
          Messaging.SingleEmailMessage email = populateEmailData(request, oweaEmailIdMap.get(request.fromAddress));
          emailsToSend.add(email);
      }
      Messaging.sendEmail(emailsToSend);
  }

  private static Map<String, Id> getOrgWideEmailAddressIdMap(List<EmailRequest> emailRequests) {
    Set<String> oweaSenderAddresses = new Set<String>();

      for (EmailRequest request : emailRequests) {
        if(request.senderType == 'OrgWideEmailAddress') {
        oweaSenderAddresses.add(request.fromAddress);
      }}

      List<OrgWideEmailAddress> owea = [SELECT Id, Address FROM OrgWideEmailAddress WHERE Address IN :oweaSenderAddresses];

      Map<String, Id> oweaMap = new Map<String, Id>();
      for (OrgWideEmailAddress email : owea) {
        oweaMap.put(email.Address, email.Id);
      }
      return oweaMap;
  }

  private static Messaging.SingleEmailMessage populateEmailData(EmailRequest request, String oweaId) {
    Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();

    if (String.isNotBlank(request.subject)) { email.setSubject(request.subject); }
    if (String.isNotBlank(request.body)) { email.setPlainTextBody(request.body); }
    if (String.isNotBlank(request.richTextBody)) { email.setHtmlBody(request.richTextBody);}
    if (request.toAddress != null) { email.setToAddresses(new List<String>{request.toAddress}); }
    if (String.isNotBlank(request.replyTo)) { email.setReplyTo(request.replyTo); }
    if (String.isNotBlank(request.senderDisplayName)) { email.setSenderDisplayName(request.senderDisplayName); }
    if (request.ccAddresses != null) { email.setCcAddresses(request.ccAddresses); }
    if (request.bccAddresses != null) { email.setBccAddresses(request.bccAddresses); }
    if (request.templateId != null) { email.setTemplateId(request.templateId); }
    if (request.targetObjectId != null) { email.setTargetObjectId(request.targetObjectId); }
    if (request.whatId != null) { email.setWhatId(request.whatId); }
    if (String.isNotBlank(oweaId)) { email.setOrgWideEmailAddressId(oweaId); }
    email.setSaveAsActivity(request.logEmailOnSend == true);
    
    return email;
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
      
      @InvocableVariable(label='Rich-Text-Formatted Body')
      public String richTextBody;
      
      @InvocableVariable(label='Reply-To email address')
      public String replyTo;
      
      @InvocableVariable(label='Sender display name')
      public String senderDisplayName;
      
      @InvocableVariable(label='Sender Type' description='Optional. The type of sender who the email is sent from. Valid values are CurrentUser, DefaultWorkflowUser, OrgWideEmailAddress. The default value is CurrentUser.')
      public String senderType;
     
      @InvocableVariable(label='Email Template ID' description='Optional. The ID of the email template to use for the subject and body of the email. If Email Template ID is included, then Recipient ID is required. If the email template has merge fields from an object other than the one associated with Recipient ID, specify the record used to supply those merge fields in Related Record ID. If Email Template ID is used, it changes the API called by the action, which can impact your daily email-sending limit.')
      public Id templateId;
      
      @InvocableVariable(label='Recipient ID' description='The ID of a lead, contact, or person account to send the email to. If Log Email on Send is included, then Recipient ID is the ID of the record where the email is logged. If Email Template ID is included, then Recipient ID is required.')
      public Id targetObjectId;
      
      @InvocableVariable(label='Related Record ID' description='Optional. The ID of a non-recipient record. For example, the ID of a case record. If Log Email on Send is included, then Related Record ID is the ID of a secondary record to log the email to. In this case, the email can’t be logged if Recipient ID is a lead record. If Email Template ID is included, then Related Record ID is the ID of the non-recipient record used to populate email template merge fields.')
      public Id whatId;
      
      @InvocableVariable(label='Log Email on Send' description='Optional. The ID of the email template to use for the subject and body of the email. If Email Template ID is included, then Recipient ID is required. If the email template has merge fields from an object other than the one associated with Recipient ID, specify the record used to supply those merge fields in Related Record ID. If Email Template ID is used, it changes the API called by the action, which can impact your daily email-sending limit.')
      public Boolean logEmailOnSend;
  }
}
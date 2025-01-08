@IsTest
private class RI_SendEmailAction_TEST {
    @TestSetup
    public static void setupTestData() {
        Id folderId = [SELECT Id FROM Folder WHERE DeveloperName = 'Renegade_Automation_Templates' LIMIT 1].Id;
        EmailTemplate testTemplate = new EmailTemplate(
            Name = 'Text Template',
            DeveloperName = 'Text_Template',
            TemplateType = 'custom',
            HtmlValue = '<messaging:emailTemplate subject="Hello" recipientType="Contact" relatedToType="Account">' +
                        '<messaging:htmlEmailBody>' +
                        '<div>Dear {!recipient.LastName}, this is a test email.</div>' +
                        '</messaging:htmlEmailBody>' +
                        '</messaging:emailTemplate>',
            Subject = 'Hello {!recipient.LastName}',
            FolderId = folderId,
            IsActive = true
        );
        insert testTemplate;
    }

    @IsTest
    public static void testSendEmailForTemplate() {
        EmailTemplate testTemplate = [SELECT Id FROM EmailTemplate WHERE DeveloperName = 'Text_Template' LIMIT 1];

        Account account = RI_TestUtility.createAccount('TestA Account');
        account.VRNA__Email__c = 'account.aa@yopmail.com';
        account.Phone = '9998881111';
        account.Agency__c = 'Renegade Insurance LLC';
        account.Branch__c = 'Platform';
        account.Id = null;
        insert account;


        Contact recipientContact = new Contact(
            FirstName = 'Recipient',
            LastName = 'Contact',
            Email = 'recipientContact@renegadeinsurance.com',
            AccountId=account.Id
        );
        insert recipientContact;

        RI_SendEmailAction.EmailRequest emailRequest = new RI_SendEmailAction.EmailRequest();
        emailRequest.templateId = testTemplate.Id;
        emailRequest.ccAddresses = new List<String>{'cc@renegadeinsurance.com'};
        emailRequest.targetObjectId = recipientContact.Id;
        emailRequest.whatId = account.Id;
        emailRequest.logEmailOnSend = true;

        Test.startTest();
        RI_SendEmailAction.sendEmail(new List<RI_SendEmailAction.EmailRequest>{emailRequest});
        Test.stopTest();

        Integer emailCount = [SELECT COUNT() FROM EmailMessage];
        System.assertEquals(1, emailCount, 'One email should have been sent');
    }
    
    @IsTest
    public static void testSendEmailForInlineBody() {
        Contact recipientContact = new Contact(
            FirstName = 'Recipient',
            LastName = 'Contact',
            Email = 'recipientContact@renegadeinsurance.com'
        );
        insert recipientContact;
        
        RI_SendEmailAction.EmailRequest emailRequest = new RI_SendEmailAction.EmailRequest();
        emailRequest.fromAddress = 'test@renegadeinsurance.com';
        emailRequest.toAddress = 'recipient@renegadeinsurance.com';
        emailRequest.subject = 'Test Subject';
        emailRequest.body = 'Test Body';
        emailRequest.richTextBody = '<b>Hello {!recipient.Email}</b>';
        emailRequest.replyTo = 'replyto@renegadeinsurance.com.com';
        emailRequest.senderDisplayName = 'Test Sender';
        emailRequest.ccAddresses = new List<String>{'cc@renegadeinsurance.com'};
        emailRequest.bccAddresses = new List<String>{'bcc@renegadeinsurance.com'};
        emailRequest.targetObjectId = recipientContact.Id;
        emailRequest.logEmailOnSend = true;

        Test.startTest();
        RI_SendEmailAction.sendEmail(new List<RI_SendEmailAction.EmailRequest>{emailRequest});
        Test.stopTest();

        Integer emailCount = [SELECT COUNT() FROM EmailMessage];
        System.assertEquals(1, emailCount, 'One email should have been sent');
    }

}
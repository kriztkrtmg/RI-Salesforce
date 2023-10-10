@IsTest
private class RI_InboundLeadForm_HandleForms_TEST {
    @IsTest
    public static void testAfterInsert() {
        User adminUser = RI_TestUtility.createAdminUser();

        Partner__c partner = RI_TestUtility.createPartner();
        System.runAs(adminUser) {
	        insert partner;
        }

        Inbound_Lead_Form__c inboundLeadForm = RI_TestUtility.createInboundLeadForm(adminUser);
        inboundLeadForm.Id = null;
        inboundLeadForm.Partner__c = partner.Id;

        System.runAs(adminUser) {
	        insert inboundLeadForm;            
        }

        Test.startTest();
        {
            Inbound_Lead_Form__c formObj = [SELECT Id, Partner__r.Name FROM Inbound_Lead_Form__c WHERE Id = :inboundLeadForm.Id];
            System.assertEquals(formObj.Partner__r.Name, 'UT Partner', 'Inbound Lead form not created');
        }
        Test.stopTest();
    }

    @IsTest
    public static void testAfterUpdate() {
        User adminUser = RI_TestUtility.createAdminUser();
        
        Inbound_Lead_Form_Branding__c brandingMetadata = new Inbound_Lead_Form_Branding__c(
        	Name = adminUser.Alias,
            Display_Name__c = 'Admin User',
            Profile_Image__c = 'https://example.com',
            User__c = adminUser.Id
        );

        System.runAs(adminUser) {
            insert brandingMetadata;
        }

        Partner__c partner = RI_TestUtility.createPartner();
        
        System.runAs(adminUser) {
            insert partner;
        }

        Inbound_Lead_Form__c inboundLeadForm = RI_TestUtility.createInboundLeadForm(adminUser);
        inboundLeadForm.Id = null;
        inboundLeadForm.Partner__c = partner.Id;

        System.runAs(adminUser) {
	        insert inboundLeadForm;            
        }
        inboundLeadForm.Source__c = 'Renegade';
        System.runAs(adminUser) {
	        update inboundLeadForm;
        }

        Test.startTest();
        {
            Inbound_Lead_Form__c formObj = [SELECT Id, Source__c FROM Inbound_Lead_Form__c WHERE Id = :inboundLeadForm.Id];
            System.assertEquals(formObj.Source__c, 'Renegade', 'Inbound Lead form not updated');
        }
        Test.stopTest();
    }
}
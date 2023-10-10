public with sharing class RI_InboundLeadForm_RequestHelper {
    
    /**
     * Method to get Partner Ids for a given
     * Inbound Lead Form
     */
    public static List<Id> getPartnerIds(List<Inbound_Lead_Form__c> inboundLeadForms) {
        List<Id> partnerIds = new List<Id>();
        for (Inbound_Lead_Form__c inboundLeadForm : inboundLeadForms) {
            if (String.isNotBlank(inboundLeadForm.Partner__c)) {
                partnerIds.add(inboundLeadForm.Partner__c);
            }
        }
        return partnerIds;
    }

    /**
     * Method to build post request
     */
    public static RI_InboundLeadFormPostRequest buildPostRequest(
        Inbound_Lead_Form__c inboundLeadForm,
        RI_InboundLeadFormMeta meta
    ) {
        User user = meta.agent;
        Partner__c referralPartner = meta.partner;
        Inbound_Lead_Form_Branding__c branding = meta.branding;
        RI_InboundLeadFormPostRequest.Agent agent = new RI_InboundLeadFormPostRequest.Agent();
        agent.firstName = user.FirstName;
        agent.lastName = user.LastName;
        if (branding != null && String.isNotBlank(branding.Display_Name__c)){
            agent.displayName = branding.Display_Name__c;
        }
        if (branding !=null && String.isNotBlank(branding.Profile_Image__c)){
            agent.avatar = branding.Profile_Image__c;
        }
        agent.email = user.Email;
        agent.phoneNumber = user.Phone;

        List<String> formattedTemplates = new List<String>();
        if (inboundLeadForm.Template__c.contains('PL Policies')) {
            formattedTemplates.addAll(RI_InboundLeadFormHelper.PL_POLICIES_TEMPLATES);
        } else {
            for (String template : inboundLeadForm.Template__c.split(';')) {
                formattedTemplates.add(template.toUpperCase());
            }
        }
       
        RI_InboundLeadFormPostRequest formPostRequest = new RI_InboundLeadFormPostRequest();
        RI_InboundLeadFormPostRequest.Partner partner;
        if(referralPartner != null){
            partner = new RI_InboundLeadFormPostRequest.Partner();
            RI_InboundLeadFormPostRequest.Contact contact = new RI_InboundLeadFormPostRequest.Contact();
            //add contact object mapped to referral partner object
            contact.id = referralPartner.Id;
            contact.name = referralPartner.Name;
            contact.email = String.isNotBlank(referralPartner.Email__c) ? referralPartner.Email__c : '';
            //update partner object with the referral partner's account info with branding meta data
            partner.contact = contact;
            if(referralPartner.Company__c != null) {
                //TODO These partners have to be set in the saperate task
                //partner.logo = String.isNotBlank(referralPartner.Company__r.Logo_URL__c) ? referralPartner.Company__r.Logo_URL__c : '';
                partner.name = referralPartner.Company__r.Name;
                partner.id = referralPartner.Company__r.Id;
                //partner.welcomeMessage = String.isNotBlank(referralPartner.Company__r.Welcome_Message__c) ? referralPartner.Company__r.Welcome_Message__c : '';
            	//partner.tncLink = String.isNotBlank(referralPartner.Company__r.tncLink__c) ? referralPartner.Company__r.tncLink__c : '';
            }
        }
        formPostRequest.active = inboundLeadForm.Active__c;
        formPostRequest.insuredFormId = inboundLeadForm.Id;
        formPostRequest.source = inboundLeadForm.Source__c;
        formPostRequest.type = inboundLeadForm.Type__c.toUpperCase();
        formPostRequest.templates = formattedTemplates;
        formPostRequest.formName = inboundLeadForm.Name;
        formPostRequest.agent = agent;
        formPostRequest.partner = partner;
        formPostRequest.isMarketing = inboundLeadForm.Is_Marketing__c;
        if (String.isNotBlank(inboundLeadForm.UUID__c)) {
            formPostRequest.campaignId = inboundLeadForm.UUID__c;
        }

        return formPostRequest;
    }

    /**
     * Method to build put request
     */
    public static RI_InboundLeadFormPutRequest buildPutRequest(
        Inbound_Lead_Form__c inboundLeadForm,
        RI_InboundLeadFormMeta meta
    ) {
        User user = meta.agent;
        Partner__c referralPartner = meta.partner;
        Inbound_Lead_Form_Branding__c branding = meta.branding;
        
        // Building the Agent wrapper first
        RI_InboundLeadFormPutRequest.Agent agent = new RI_InboundLeadFormPutRequest.Agent();
        agent.firstName = user.FirstName;
        agent.lastName = user.LastName;
        if (branding != null && String.isNotBlank(branding.Display_Name__c)){
            agent.displayName = branding.Display_Name__c;
        }
        if (branding !=null && String.isNotBlank(branding.Profile_Image__c)){
            agent.avatar = branding.Profile_Image__c;
        }
        agent.email = user.Email;
        agent.phoneNumber = user.Phone;

        // Then building the PUT Request Wrapper
        RI_InboundLeadFormPutRequest formPutRequest = new RI_InboundLeadFormPutRequest();
        formPutRequest.active = inboundLeadForm.Active__c;
        formPutRequest.insuredFormId = inboundLeadForm.Id;

        List<String> formattedTemplates = new List<String>();
        if (inboundLeadForm.Template__c.contains('PL Policies')) {
            formattedTemplates.addAll(RI_InboundLeadFormHelper.PL_POLICIES_TEMPLATES);
        } else {
            for (String template : inboundLeadForm.Template__c.split(';')) {
                formattedTemplates.add(template.toUpperCase());
            }
        }
        RI_InboundLeadFormPutRequest.Partner partner;
        if(referralPartner != null){
            partner = new RI_InboundLeadFormPutRequest.Partner();
            RI_InboundLeadFormPutRequest.Contact contact = new RI_InboundLeadFormPutRequest.Contact();
            //add contact object mapped to referral partner object
            contact.id = referralPartner.Id;
            contact.name = referralPartner.Name;
            contact.email = String.isNotBlank(referralPartner.Email__c) ? referralPartner.Email__c : '';
            //update partner object with the referral partner's account info with branding meta data
            partner.contact = contact;
            if(referralPartner.Company__c != null) {
                
                //TODO These partners have to be set in the saperate task
                //partner.logo = String.isNotBlank(referralPartner.Company__r.Logo_URL__c) ? referralPartner.Company__r.Logo_URL__c : '';
                partner.name = referralPartner.Company__r.Name;
                partner.id = referralPartner.Company__r.Id;
                //partner.welcomeMessage = String.isNotBlank(referralPartner.Company__r.Welcome_Message__c) ? referralPartner.Company__r.Welcome_Message__c : '';
                //partner.tncLink = String.isNotBlank(referralPartner.Company__r.tncLink__c) ? referralPartner.Company__r.tncLink__c : '';    
            }
        }
        formPutRequest.source = inboundLeadForm.Source__c;
        formPutRequest.type = inboundLeadForm.Type__c.toUppercase();
        formPutRequest.templates = formattedTemplates;
        formPutRequest.formName = inboundLeadForm.Name;
        formPutRequest.qrCode = inboundLeadForm.QR_Code__c;
        formPutRequest.campaignId = inboundLeadForm.UUID__c;
        formPutRequest.link = inboundLeadForm.Link__c;
        formPutRequest.agent = agent;
        formPutRequest.partner = partner;

        return formPutRequest;
    }
}
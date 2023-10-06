public class TA_InboundLeadForm_HandleForms {
 public static void createInboundLeadForm(List<Inbound_Lead_Form__c> newList) {
        Map<Id, InboundLeadFormPostRequest> formPostRequests = new Map<Id, InboundLeadFormPostRequest>();
        Map<Id, Id> userIdByInboundLeadFormIds = new Map<Id, Id>();
        List<Id> userIds = new List<Id>();
        // Here we're gathering all of the OwnerIds to be able to map the Users
        // to Inbound Lead Forms when creating the POST Wrappers.
        // out the Owner's User record for each Inbound Lead Form.
        for (Inbound_Lead_Form__c inboundLeadForm : newList) {
            userIds.add(inboundLeadForm.OwnerId);
        }
       
        Map<Id, User> userByUserIds = new Map<Id, User>(UserSelector.getUsersByIds(userIds));
       
        if (userByUserIds.isEmpty()) {
            return;
        }

        List<Id> referralPartnerIds = getPartnerIds(newList);
        //partnerId vs referral partner's map
        Map<Id, Partner__c> referralPartnersMap = new Map<Id, Partner__c>(PartnerSelector.getPartnersByPartnerIds(referralPartnerIds));

        Map<Id, Inbound_Lead_Form_Branding__c> userVsBranding = 
            new Map<Id, Inbound_Lead_Form_Branding__c>(InboundLeadFormBrandingSelector.getInboundLeadFormBrandingForUsers(userIds));
        for (Inbound_Lead_Form__c inboundLeadForm : newList) {
            if (userByUserIds.containsKey(inboundLeadForm.OwnerId)) {
                Partner__c referralPartner = referralPartnersMap.get(inboundLeadForm.Partner__c);
                Inbound_Lead_Form_Branding__c branding = userVsBranding.get(inboundLeadForm.OwnerId);
                InboundLeadFormMeta meta = new InboundLeadFormMeta();
                meta.agent = userByUserIds.get(inboundLeadForm.OwnerId);
                meta.partner = referralPartner;
                meta.branding = branding;
                formPostRequests.put(
                    inboundLeadForm.Id,
                    buildPostRequest(inboundLeadForm, meta)
                );
            }
        }

        if (formPostRequests.isEmpty()) {
            return;
        }

        if (!Test.isRunningTest()) {
            System.enqueueJob(new InboundLeadFormPostQueueable(formPostRequests));
        }
    }

    public static void updateInboundLeadForm( List<Inbound_Lead_Form__c> newList, List<Inbound_Lead_Form__c> oldList ) {
        Map<Id, Inbound_Lead_Form__c> oldMap = new Map<Id, Inbound_Lead_Form__c>(oldList);
        Map<Id, InboundLeadFormPutRequest> formPutRequestsByIds = new Map<Id, InboundLeadFormPutRequest>();
        List<Inbound_Lead_Form__c> inboundLeadFormsForRequests = new List<Inbound_Lead_Form__c>();
        List<Id> userIds = new List<Id>();
        for (Inbound_Lead_Form__c updatedInboundLeadForm : newList) {
            // Check for updates to the three fields that we get back from the API Response:
            // QR_Code__c, UUID__c for Campaign Id, Link__c, then if those aren't being populated,
            // then create the wrappers to callout to PUT the Inbound Lead Form in Insured API
            if (
                oldMap.get(updatedInboundLeadForm.Id).QR_Code__c != updatedInboundLeadForm.QR_Code__c &&
                oldMap.get(updatedInboundLeadForm.Id).UUID__c != updatedInboundLeadForm.UUID__c &&
                oldMap.get(updatedInboundLeadForm.Id).Link__c != updatedInboundLeadForm.Link__c
            ) {
                continue;
            } else if (
                oldMap.get(updatedInboundLeadForm.Id).Name == updatedInboundLeadForm.Name &&
                oldMap.get(updatedInboundLeadForm.Id).Template__c == updatedInboundLeadForm.Template__c &&
                oldMap.get(updatedInboundLeadForm.Id).Source__c == updatedInboundLeadForm.Source__c &&
                oldMap.get(updatedInboundLeadForm.Id).Type__c == updatedInboundLeadForm.Type__c &&
                oldMap.get(updatedInboundLeadForm.Id).Partner__c == updatedInboundLeadForm.Partner__c && 
                oldMap.get(updatedInboundLeadForm.Id).Active__c == updatedInboundLeadForm.Active__c && 
                oldMap.get(updatedInboundLeadForm.Id).OwnerId == updatedInboundLeadForm.OwnerId
            ) {
                // Continuing so we don't end up in an infinite loop after the insert and POST callout.
                continue;
            }
            userIds.add(updatedInboundLeadForm.OwnerId);
            inboundLeadFormsForRequests.add(updatedInboundLeadForm);
        }
        // Now to query out the Users for Owner User details
        Map<Id, User> userByUserIds = new Map<Id, User>(UserSelector.getUsersByIds(userIds));
        if (userByUserIds.isEmpty()) {
            return;
        }

        List<Id> referralPartnerIds = getPartnerIds(newList);

        Map<Id, Partner__c> referralPartnersMap = new Map<Id, Partner__c>(PartnerSelector.getPartnersByPartnerIds(referralPartnerIds));
        Map<Id, Inbound_Lead_Form_Branding__c> userVsBranding = 
        new Map<Id, Inbound_Lead_Form_Branding__c>(InboundLeadFormBrandingSelector.getInboundLeadFormBrandingForUsers(userIds));

        for (Inbound_Lead_Form__c inboundLeadForm : inboundLeadFormsForRequests) {
            if (userByUserIds.containsKey(inboundLeadForm.OwnerId)) {
                Partner__c referralPartner = referralPartnersMap.get(inboundLeadForm.Partner__c);
                Inbound_Lead_Form_Branding__c branding = userVsBranding.get(inboundLeadForm.OwnerId);
                InboundLeadFormMeta meta = new InboundLeadFormMeta();
                meta.agent = userByUserIds.get(inboundLeadForm.OwnerId);
                meta.partner = referralPartner;
                meta.branding = branding;
                formPutRequestsByIds.put(
                    inboundLeadForm.Id,
                    buildPutRequest(inboundLeadForm, meta)
                );
            }
        }

        if (formPutRequestsByIds.isEmpty()) {
            return;
        }

        // Pass this into a queueable with the list of wrappers to send
        if (!Test.isRunningTest()) {
            System.enqueueJob(new InboundLeadFormPutQueueable(formPutRequestsByIds));
        }
    }

    public static List<Id> getPartnerIds(List<Inbound_Lead_Form__c> inboundLeadForms) {
        List<Id> partnerIds = new List<Id>();
        for (Inbound_Lead_Form__c inboundLeadForm : inboundLeadForms) {
            if (String.isNotBlank(inboundLeadForm.Partner__c)) {
                partnerIds.add(inboundLeadForm.Partner__c);
            }
        }
        return partnerIds;
    }

    @TestVisible
    private static InboundLeadFormPostRequest buildPostRequest(
        Inbound_Lead_Form__c inboundLeadForm,
        InboundLeadFormMeta meta
    ) {
        User user = meta.agent;
        Partner__c referralPartner = meta.partner;
        Inbound_Lead_Form_Branding__c branding = meta.branding;
        InboundLeadFormPostRequest.Agent agent = new InboundLeadFormPostRequest.Agent();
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
            formattedTemplates.addAll(InboundLeadFormHelper.PL_POLICIES_TEMPLATES);
        } else {
            for (String template : inboundLeadForm.Template__c.split(';')) {
                formattedTemplates.add(template.toUpperCase());
            }
        }
       
        InboundLeadFormPostRequest formPostRequest = new InboundLeadFormPostRequest();
        InboundLeadFormPostRequest.Partner partner;
        if(referralPartner != null){
            partner = new InboundLeadFormPostRequest.Partner();
            InboundLeadFormPostRequest.Contact contact = new InboundLeadFormPostRequest.Contact();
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

    @TestVisible
    private static InboundLeadFormPutRequest buildPutRequest(
        Inbound_Lead_Form__c inboundLeadForm,
        InboundLeadFormMeta meta
    ) {
        User user = meta.agent;
        Partner__c referralPartner = meta.partner;
        Inbound_Lead_Form_Branding__c branding = meta.branding;
        
        // Building the Agent wrapper first
        InboundLeadFormPutRequest.Agent agent = new InboundLeadFormPutRequest.Agent();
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
        InboundLeadFormPutRequest formPutRequest = new InboundLeadFormPutRequest();
        formPutRequest.active = inboundLeadForm.Active__c;
        formPutRequest.insuredFormId = inboundLeadForm.Id;

        List<String> formattedTemplates = new List<String>();
        if (inboundLeadForm.Template__c.contains('PL Policies')) {
            formattedTemplates.addAll(InboundLeadFormHelper.PL_POLICIES_TEMPLATES);
        } else {
            for (String template : inboundLeadForm.Template__c.split(';')) {
                formattedTemplates.add(template.toUpperCase());
            }
        }
        InboundLeadFormPutRequest.Partner partner;
        if(referralPartner != null){
            partner = new InboundLeadFormPutRequest.Partner();
            InboundLeadFormPutRequest.Contact contact = new InboundLeadFormPutRequest.Contact();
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
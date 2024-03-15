@SuppressWarnings('PMD.CognitiveComplexity')
/**
 * Handler class for Inbound Lead Form
 */
public with sharing class RI_Inbound_Lead_Form {

    private List<Inbound_Lead_Form__c> inboundLeadFormList;
    private Map<Id, Inbound_Lead_Form__c> oldInboundLeadFormMap;

    public RI_Inbound_Lead_Form(List<Inbound_Lead_Form__c> inboundLeadFormList, Map<Id, Inbound_Lead_Form__c> oldInboundLeadFormMap) {
        this.inboundLeadFormList = inboundLeadFormList;
        this.oldInboundLeadFormMap = oldInboundLeadFormMap;
    }

    public void execute(){
        if(Trigger.isAfter){
            if(Trigger.isInsert){
                createInboundLeadForm();
                shareIblfWithAgencyMembers();
            }
            else if(Trigger.isUpdate){
                updateInboundLeadForm();
            }
        }
    }

    /**
     * Method to create Inbound Lead form
     */
    private void createInboundLeadForm() {
        Map<Id, RI_InboundLeadFormPostRequest> formPostRequests = new Map<Id, RI_InboundLeadFormPostRequest>();
        Map<Id, Id> userIdByInboundLeadFormIds = new Map<Id, Id>();
        List<Id> userIds = new List<Id>();
        // Here we're gathering all of the OwnerIds to be able to map the Users
        // to Inbound Lead Forms when creating the POST Wrappers.
        // out the Owner's User record for each Inbound Lead Form.
        for (Inbound_Lead_Form__c inboundLeadForm : this.inboundLeadFormList) {
            userIds.add(inboundLeadForm.OwnerId);
        }
       
        Map<Id, User> userByUserIds = new Map<Id, User>(RI_UserSelector.getUsersByIds(userIds));
       
        if (userByUserIds.isEmpty()) {
            return;
        }

        List<Id> referralPartnerIds = RI_InboundLeadForm_RequestHelper.getPartnerIds(this.inboundLeadFormList);
        //partnerId vs referral partner's map
        Map<Id, Partner__c> referralPartnersMap = new Map<Id, Partner__c>(RI_PartnerSelector.getPartnersByPartnerIds(referralPartnerIds));

        Map<Id, Inbound_Lead_Form_Branding__c> userVsBranding = 
            new Map<Id, Inbound_Lead_Form_Branding__c>(RI_InboundLeadFormBrandingSelector.getInboundLeadFormBrandingForUsers(userIds));
        for (Inbound_Lead_Form__c inboundLeadForm : this.inboundLeadFormList) {
            if (userByUserIds.containsKey(inboundLeadForm.OwnerId)) {
                Partner__c referralPartner = referralPartnersMap.get(inboundLeadForm.Partner__c);
                Inbound_Lead_Form_Branding__c branding = userVsBranding.get(inboundLeadForm.OwnerId);
                RI_InboundLeadFormMeta meta = new RI_InboundLeadFormMeta();
                meta.agent = userByUserIds.get(inboundLeadForm.OwnerId);
                meta.partner = referralPartner;
                meta.branding = branding;
                formPostRequests.put(
                    inboundLeadForm.Id,
                    RI_InboundLeadForm_RequestHelper.buildPostRequest(inboundLeadForm, meta)
                );
            }
        }

        if (formPostRequests.isEmpty()) {
            return;
        }

        if (!Test.isRunningTest()) {
            System.enqueueJob(new RI_InboundLeadFormPostQueueable(formPostRequests));
        }
    }

    /**
     * Method to update Inbound Lead Form
     */
    private void updateInboundLeadForm() {
        Map<Id, RI_InboundLeadFormPutRequest> formPutRequestsByIds = new Map<Id, RI_InboundLeadFormPutRequest>();
        List<Inbound_Lead_Form__c> inboundLeadFormsForRequests = new List<Inbound_Lead_Form__c>();
        List<Id> userIds = new List<Id>();
        for (Inbound_Lead_Form__c updatedInboundLeadForm : this.inboundLeadFormList) {
            // Check for updates to the three fields that we get back from the API Response:
            // QR_Code__c, UUID__c for Campaign Id, Link__c, then if those aren't being populated,
            // then create the wrappers to callout to PUT the Inbound Lead Form in Insured API
            if (
                this.oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).QR_Code__c != updatedInboundLeadForm.QR_Code__c &&
                this.oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).UUID__c != updatedInboundLeadForm.UUID__c &&
                this.oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Link__c != updatedInboundLeadForm.Link__c
            ) {
                continue;
            } else if (
                this.oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Name == updatedInboundLeadForm.Name &&
                this.oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Template__c == updatedInboundLeadForm.Template__c &&
                this.oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Source__c == updatedInboundLeadForm.Source__c &&
                this.oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Type__c == updatedInboundLeadForm.Type__c &&
                this.oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Partner__c == updatedInboundLeadForm.Partner__c && 
                this.oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).Active__c == updatedInboundLeadForm.Active__c && 
                this.oldInboundLeadFormMap.get(updatedInboundLeadForm.Id).OwnerId == updatedInboundLeadForm.OwnerId
            ) {
                // Continuing so we don't end up in an infinite loop after the insert and POST callout.
                continue;
            }
            userIds.add(updatedInboundLeadForm.OwnerId);
            inboundLeadFormsForRequests.add(updatedInboundLeadForm);
        }
        // Now to query out the Users for Owner User details
        Map<Id, User> userByUserIds = new Map<Id, User>(RI_UserSelector.getUsersByIds(userIds));
        if (userByUserIds.isEmpty()) {
            return;
        }

        List<Id> referralPartnerIds = RI_InboundLeadForm_RequestHelper.getPartnerIds(this.inboundLeadFormList);

        Map<Id, Partner__c> referralPartnersMap = new Map<Id, Partner__c>(RI_PartnerSelector.getPartnersByPartnerIds(referralPartnerIds));
        Map<Id, Inbound_Lead_Form_Branding__c> userVsBranding = 
        new Map<Id, Inbound_Lead_Form_Branding__c>(RI_InboundLeadFormBrandingSelector.getInboundLeadFormBrandingForUsers(userIds));

        for (Inbound_Lead_Form__c inboundLeadForm : inboundLeadFormsForRequests) {
            if (userByUserIds.containsKey(inboundLeadForm.OwnerId)) {
                Partner__c referralPartner = referralPartnersMap.get(inboundLeadForm.Partner__c);
                Inbound_Lead_Form_Branding__c branding = userVsBranding.get(inboundLeadForm.OwnerId);
                RI_InboundLeadFormMeta meta = new RI_InboundLeadFormMeta();
                meta.agent = userByUserIds.get(inboundLeadForm.OwnerId);
                meta.partner = referralPartner;
                meta.branding = branding;
                formPutRequestsByIds.put(
                    inboundLeadForm.Id,
                    RI_InboundLeadForm_RequestHelper.buildPutRequest(inboundLeadForm, meta)
                );
            }
        }

        if (formPutRequestsByIds.isEmpty()) {
            return;
        }

        // Pass this into a queueable with the list of wrappers to send
        if (!Test.isRunningTest()) {
            System.enqueueJob(new RI_InboundLeadFormPutQueueable(formPutRequestsByIds));
        }
    }
    
    /**
     * Method to share IBLF records with Agency Members
     * when the IBLF record is inserted
     */
    private void shareIblfWithAgencyMembers(){
        
        Map<Id, Id> iblfOwnerIblfIdMap = new Map<Id, Id>();
        Map<Id, Set<Id>> retailAgencyMemberAgencyMap = new Map<Id, Set<Id>>();
        Map<Id, Id> hiveAgencyMemberAgencyMap = new Map<Id, Id>();
        Map<Id, Id> subProducerToProducerUserMap = new Map<Id, Id>();
        Map<Id, Id> platformAgencyMemberAgencyMap = new Map<Id, Id>();
        
        List<Inbound_Lead_Form__Share> iblfShareList = new List<Inbound_Lead_Form__Share>();
        
        for(Inbound_Lead_Form__c iblf : inboundLeadFormList){
            iblfOwnerIblfIdMap.put(iblf.OwnerId, iblf.Id);
        }
        
        List<Agency_Member__c> agencyMemberList = [SELECT Id, 
                                                   User__c,
                                                   Agency__c,
                                                   Agency__r.Agency_Status__c,
                                                   Agency__r.Agency_Type__c,
                                                   Primary_Producer__c,
                                                   Agency_Member_Role__c
                                                   FROM Agency_Member__c WHERE User__c IN : iblfOwnerIblfIdMap.keySet()];
        
        if(agencyMemberList.size() > 0){
            for(Agency_Member__c agencyMember : agencyMemberList){
                if(agencyMember.Agency__r.Agency_Status__c == RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE 
                   && agencyMember.Agency__r.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL){
                       //Assuming that a same user can belong to two different Agencies
                       if (retailAgencyMemberAgencyMap.containsKey(agencyMember.User__c)){
                        retailAgencyMemberAgencyMap.get(agencyMember.User__c).add(agencyMember.Agency__c);
                       } else {
                        retailAgencyMemberAgencyMap.put(agencyMember.User__c, new Set<Id>{agencyMember.Agency__c});
                       }
                }
                else if(agencyMember.Agency__r.Agency_Status__c == RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE 
                   && agencyMember.Agency__r.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM){
                       if( agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER){
                       //Assuming a sub producer cannot have multiple primary producers
                       subProducerToProducerUserMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
                        }
                        platformAgencyMemberAgencyMap.put(agencyMember.User__c, agencyMember.Agency__c);
                    }
                else if(agencyMember.Agency__r.Agency_Status__c == RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE 
                && agencyMember.Agency__r.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE){
                    if( agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER){
                     subProducerToProducerUserMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
                    } 
                    //create map of agencyMember and agency
                    hiveAgencyMemberAgencyMap.put(agencyMember.User__c, agencyMember.Agency__c);
             }
            }
            
            if(retailAgencyMemberAgencyMap.size() > 0){
                iblfShareList.addAll(getRetailIblfShareList(inboundLeadFormList, retailAgencyMemberAgencyMap));
            }

            if(hiveAgencyMemberAgencyMap.size() > 0){
                iblfShareList.addAll(getHiveManagerIblfShareList(inboundLeadFormList, hiveAgencyMemberAgencyMap));
            }
            
            if(subProducerToProducerUserMap.size() > 0){
                iblfShareList.addAll(getProducerSubProducerShareList(inboundLeadFormList, subProducerToProducerUserMap));
            }

            if(platformAgencyMemberAgencyMap.size() > 0){
                iblfShareList.addAll(getPlatformIblfShareList(inboundLeadFormList, platformAgencyMemberAgencyMap));
            }
            
            if(iblfShareList.size() > 0){
                new RI_WO_IBLF().insertIblfShareObjects(iblfShareList);
            }
        }
    }
    
    /**
     * Method to return Iblf Share Object
     * for Retail Agency
     */
    private List<Inbound_Lead_Form__Share> getRetailIblfShareList(List<Inbound_Lead_Form__c> iblfList, Map<Id, Set<Id>> retailAgencyMemberAgencyMap){
        List<Inbound_Lead_Form__Share> iblfShareList = new List<Inbound_Lead_Form__Share>();
        Set<Id> allAgenciesSet = new Set<Id>();

        for (Set<Id> agency: retailAgencyMemberAgencyMap.values()) {
            allAgenciesSet.addAll(agency);
        }

        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
            SELECT Id, (
                SELECT Id, User__c, Agency_Member_Role__c FROM Agency_Members__r
            )
            FROM Agency__c
            WHERE Id IN : allAgenciesSet
        ]);
        
        for(Inbound_Lead_Form__c iblf : iblfList){
            Id iblfId = iblf.Id;
            Set<Id> agencyIds = retailAgencyMemberAgencyMap.get(iblf.OwnerId);
            
            for (Id agencyId : agencyIds){
                if(agencyMap.containsKey(agencyId)){
                    List<Agency_Member__c> siblingAgencyMembers = agencyMap.get(agencyId).Agency_Members__r;
                    for(Agency_Member__c agencyMember : siblingAgencyMembers){
                        if(iblf.OwnerId != agencyMember.User__c){
                            if(agencyMember.Agency_Member_Role__c != RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER){
                                iblfShareList.add(new Inbound_Lead_Form__Share(
                                ParentId = iblf.Id,
                                AccessLevel = 'Edit',
                                RowCause = 'Manual',
                                UserOrGroupId = agencyMember.User__c
                            ));
                            }                      
                        }
                    }
                }
            }
            
        }
        return iblfShareList;
    }
    
    /**
     * Method to return Iblf Share Object
     * based on Producer SubProducer hierarchy
     */
    private List<Inbound_Lead_Form__Share> getProducerSubProducerShareList(List<Inbound_Lead_Form__c> iblfList, Map<Id, Id> subProducerToProducerUserMap){
        List<Inbound_Lead_Form__Share> iblfShareList = new List<Inbound_Lead_Form__Share>();
        
        for(Inbound_Lead_Form__c iblf : iblfList){
            if(subProducerToProducerUserMap.containsKey(iblf.OwnerId)){
                iblfShareList.add(new Inbound_Lead_Form__Share(
                    ParentId = iblf.Id,
                    AccessLevel = 'Edit',
                    RowCause = 'Manual',
                    UserOrGroupId = subProducerToProducerUserMap.get(iblf.OwnerId)
                ));
            }
        }
        
        return iblfShareList;
    }
    

/**
     * Method to return iblf Share Object
     * for Hive Agency
     */
    private List<Inbound_Lead_Form__Share> getHiveManagerIblfShareList(List<Inbound_Lead_Form__c> iblfList, Map<Id, Id> hiveAgencyMemberAgencyMap){
        List<Inbound_Lead_Form__Share> iblfShareList = new List<Inbound_Lead_Form__Share>();
        
        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
            SELECT Id, (
                SELECT Id, User__c FROM Agency_Members__r where Agency_Member_Role__c IN : RI_Agency_Member.MANAGER_ROLES
            )
            FROM Agency__c
            WHERE Id IN : hiveAgencyMemberAgencyMap.values()
        ]);
        
        for(Inbound_Lead_Form__c iblf : iblfList){
            Id iblfId = iblf.Id;
            Id agencyId = hiveAgencyMemberAgencyMap.get(iblf.OwnerId);
            
            if(agencyMap.containsKey(agencyId)){
                List<Agency_Member__c> hiverManagers = agencyMap.get(agencyId).Agency_Members__r;
                for(Agency_Member__c agencyMember : hiverManagers){
                    if(iblf.OwnerId != agencyMember.User__c){
                        iblfShareList.add(new Inbound_Lead_Form__Share(
                            ParentId = iblf.Id,
                            AccessLevel = 'Edit',
                            RowCause = 'Manual',
                            UserOrGroupId = agencyMember.User__c
                        ));
                    }
                }
            }
        }
        return iblfShareList;
    }

    /**
     * Method to return Account Share Object
     * for Platform Agency
     */
    private List<Inbound_Lead_Form__Share> getPlatformIblfShareList(List<Inbound_Lead_Form__c> iblfList, Map<Id, Id> platformAgencyMemberAgencyMap){
        List<Inbound_Lead_Form__Share> iblfShareList = new List<Inbound_Lead_Form__Share>();
        
        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
            SELECT Id, (
                SELECT Id, User__c FROM Agency_Members__r where Agency_Member_Role__c IN : RI_Agency_Member.MANAGER_ROLES
            )
            FROM Agency__c
            WHERE Id IN : platformAgencyMemberAgencyMap.values()
        ]);
        
        for(Inbound_Lead_Form__c iblf : iblfList){
            Id accountId = iblf.Id;
            Id agencyId = platformAgencyMemberAgencyMap.get(iblf.OwnerId);
            
            if(agencyMap.containsKey(agencyId)){
                List<Agency_Member__c> platformManagers = agencyMap.get(agencyId).Agency_Members__r;
                for(Agency_Member__c agencyMember : platformManagers){
                    if(iblf.OwnerId != agencyMember.User__c){
                        iblfShareList.add(new Inbound_Lead_Form__Share(
                            ParentId = iblf.Id,
                            AccessLevel = 'Edit',
                            RowCause = 'Manual',
                            UserOrGroupId = agencyMember.User__c
                        ));
                    }
                }
            }
        }
        return iblfShareList;
    }

    /**
     * Without Sharing is used because we are trying to give access
     * of records to the User who doesn't have the access
     */
    private without sharing class RI_WO_IBLF{
        private void insertIblfShareObjects(List<Inbound_Lead_Form__Share> iblfShareList){
            List<Database.SaveResult> result = Database.insert(iblfShareList, false);
        }
    }
}
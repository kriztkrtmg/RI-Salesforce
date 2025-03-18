/**
 * @description       : 
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 03-18-2025
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_OutreachFormService {
    public static final String OURTREACH_ENDPOINT = '/precis/impl/api/v1/outboundleads/outreaches';
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();

    public static RI_OutreachPostResponse makeOutreachPostCallout(RI_OutreachPostRequest requestWrapper) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + OURTREACH_ENDPOINT);

        params.setPayload(JSON.serialize(requestWrapper));
        params.setHeaderMap(
            new Map<String, Object>{
                'Content-Type' => 'application/json',
                'Accept' => '*/*',
                'Accept-Encoding' => 'gzip, deflate, br',
                'Connection' => 'keep-alive'
            }
        );
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

        String response = (String) RI_HttpCalloutUtility.doPost(params);

        if (null != response) {
            PostResponseWrapper responseWrapper = (PostResponseWrapper) JSON.deserialize(
                response,
                PostResponseWrapper.class
            );
            return responseWrapper.data;
        }

        return null;
    }

    public static void updateOutreachStatus(String status, Id outreachId) {
        if (String.isNotBlank(status) && outreachId != null) {
            try {
                Outreach__c outreach = new Outreach__c(Id = outreachId, Status__c = status);
                update outreach;
            } catch (Exception ex) {
                Logger.error(ex.getMessage(), ex);
                Logger.saveLog();
            }
        }
    }

    static String getToken() {
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }

    public class PostResponseWrapper {
        public String status;
        public String message;
        public RI_OutreachPostResponse data;
    }

    @AuraEnabled
public static void createOutreach(String productType, String insuranceType, Id accountId) {
    Account account;
    Contact matchingContact;

    // Query the account
    account = [SELECT Id, Name, VRNA__Email__c FROM Account WHERE Id = :accountId LIMIT 1];
    System.debug('Account: ' + account);

    // Query the matching contact
    matchingContact = [SELECT Id, Email FROM Contact WHERE AccountId = :accountId AND Email = :account.VRNA__Email__c LIMIT 1];
    System.debug('Matching Contact: ' + matchingContact);

    if (account != null && matchingContact != null) {
        // Create the Outreach record
        Outreach__c newOutreach = new Outreach__c();
        newOutreach.Name = account.Name + ' - ' + productType + ' - ' + System.today().format();
        newOutreach.Account__c = accountId;
        newOutreach.Product_Type__c = productType;
        newOutreach.Insurance_Type__c = insuranceType;
        newOutreach.Contact__c = matchingContact.Id;
        newOutreach.FlowType__c = 'OUTREACH';

        System.debug('New Outreach: ' + newOutreach);

        try {
            insert newOutreach;
        } catch (DmlException e) {
            Logger.error('Error creating Outreach record: ' + e.getMessage(), e);
            Logger.saveLog();
        }
    } else {
        Logger.error('No matching contact found for Account: ' + accountId);
        Logger.saveLog();
    }
}
}
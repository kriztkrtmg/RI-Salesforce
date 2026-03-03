/**
 * @description Service class for making outreach form API callouts and managing outreach records
 * @author Binod
 * @group Default
 * @last modified on  : 05-22-2025
 **/
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_OutreachFormService {
    public static final String OURTREACH_ENDPOINT = '/precis/impl/api/v1/outboundleads/outreaches';
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();

    /**
     * @description Makes a POST callout to create an outreach
     * @param requestWrapper The request payload containing outreach details
     * @return RI_OutreachPostResponse containing the created outreach response
     */
    public static RI_OutreachPostResponse makeOutreachPostCallout(RI_OutreachPostRequest requestWrapper) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(settings.Renegade_Base_URL__c + OURTREACH_ENDPOINT);

        params.setPayload(JSON.serialize(requestWrapper));
        params.setHeaderMap(
            new Map<String, Object>{
                'Content-Type' => 'application/json',
                'Accept' => '*/*',
                'Accept-Encoding' => 'gzip, deflate, br',
                'Connection' => 'keep-alive',
                'Authorization' => getToken()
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

    /**
     * @description Updates the status of an outreach record
     * @param status The new status value
     * @param outreachId The ID of the outreach record to update
     */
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

    /**
     * @description Returns the Bearer token for Renegade API authentication
     * @return The Bearer token string
     */
    static String getToken() {
        return 'Bearer ' + RI_RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }

    /**
     * @description Response wrapper class for POST callout responses
     */
    public class PostResponseWrapper {
        public String status;
        public String message;
        public RI_OutreachPostResponse data;
    }

    /**
     * @description Creates a new outreach record for a policy (uses primary/first account contact).
     */
    @AuraEnabled
    public static void createOutreach(String productType, String insuranceType, Id policyId) {
        createOutreachWithContact(productType, insuranceType, policyId, null);
    }

    /**
     * @description Creates a new outreach record for a policy with optional contact
     * @param productType The product type for the outreach (semicolon-separated for multiple, e.g. HOME;AUTO)
     * @param insuranceType The insurance type for the outreach
     * @param policyId The ID of the policy to create outreach for
     * @param contactId Optional contact ID; when null, first account contact is used
     */
    @AuraEnabled
    public static void createOutreachWithContact(String productType, String insuranceType, Id policyId, Id contactId) {
        VRNA__Policy__c policy;
        List<Contact> accountContacts = new List<Contact>();

        // Fetches Policy + Account data in one SOQL
        policy = [
            SELECT
                Id,
                VRNA__Account__c,
                VRNA__Account__r.Name,
                VRNA__Account__r.VRNA__Email__c,
                VRNA__Primary_Producer__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];
        if (contactId == null) {
            accountContacts = [
                SELECT Id, Email
                FROM Contact
                WHERE AccountId = :policy.VRNA__Account__c
                ORDER BY IsPrimaryContact__c DESC NULLS LAST, CreatedDate DESC
                LIMIT 1
            ];
        }

        // Create the Outreach record regardless of email matching
        Outreach__c newOutreach = new Outreach__c();
        newOutreach.Name = policy.VRNA__Account__r.Name + ' - ' + productType + ' - ' + System.today().format();
        newOutreach.Account__c = policy.VRNA__Account__c;
        newOutreach.Policy__c = policyId;
        newOutreach.Product_Type__c = productType;
        newOutreach.Insurance_Type__c = insuranceType;
        newOutreach.FlowType__c = 'OUTREACH';
        newOutreach.Status__c = 'Created';

        // Set owner to primary producer if available
        if (policy.VRNA__Primary_Producer__c != null) {
            newOutreach.OwnerId = policy.VRNA__Primary_Producer__c;
        }

        if (contactId != null) {
            newOutreach.Contact__c = contactId;
        } else if (!accountContacts.isEmpty()) {
            newOutreach.Contact__c = accountContacts[0].Id;
        }

        try {
            insert newOutreach;
        } catch (DmlException e) {
            Logger.error('Error creating Outreach record: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error creating Outreach record: ' + e.getMessage());
        }
    }

    /**
     * @description Retrieves the latest contact email for an account
     * @param accountId The ID of the account
     * @return String The email address of the latest contact or account email
     */
    @AuraEnabled(cacheable=true)
    public static String getLatestContactEmail(Id accountId) {
        List<Contact> contacts = [
            SELECT Email
            FROM Contact
            WHERE AccountId = :accountId AND Email != NULL
            ORDER BY LastModifiedDate DESC, Id DESC
            LIMIT 1
        ];
        Contact latestContact = contacts.isEmpty() ? null : contacts[0];
        if (latestContact != null && String.isNotBlank(latestContact.Email)) {
            return latestContact.Email;
        } else {
            // get the Account's email
            Account account = [
                SELECT VRNA__Email__c
                FROM Account
                WHERE Id = :accountId
                LIMIT 1
            ];

            return account.VRNA__Email__c;
        }
    }

    /**
     * @description Wrapper class for outreach information
     */
    public class OutreachInfo {
        @AuraEnabled
        public Id id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String outreachUrl;
        @AuraEnabled
        public String contactName;
        @AuraEnabled
        public String contactEmail;
        @AuraEnabled
        public DateTime createdDate;
        @AuraEnabled
        public String status;
        @AuraEnabled
        public String productType;
        @AuraEnabled
        public DateTime lastModifiedDate;
    }

    /**
     * @description Retrieves all outreach records for a policy
     * @param policyId The ID of the policy
     * @return List<OutreachInfo> List of outreach information
     */
    @AuraEnabled(cacheable=true)
    public static List<OutreachInfo> getOutreachesForPolicy(Id policyId) {
        List<OutreachInfo> outreachList = new List<OutreachInfo>();

        try {
            VRNA__Policy__c policy = [
                SELECT VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];

            List<Outreach__c> outreaches = [
                SELECT
                    Id,
                    Name,
                    Outreach_URL__c,
                    Contact__r.Name,
                    Contact__r.Email,
                    CreatedDate,
                    LastModifiedDate,
                    Status__c,
                    Product_Type__c
                FROM Outreach__c
                WHERE
                    (Policy__c = :policyId
                    OR Account__c = :policy.VRNA__Account__c)
                    AND FlowType__c = 'OUTREACH'
                    AND IsRemoved__c = FALSE
                ORDER BY CreatedDate DESC
            ];

            for (Outreach__c outreach : outreaches) {
                OutreachInfo info = new OutreachInfo();
                info.id = outreach.Id;
                info.name = outreach.Name;
                info.outreachUrl = outreach.Outreach_URL__c;
                info.contactName = outreach.Contact__r?.Name;
                info.contactEmail = outreach.Contact__r?.Email;
                info.createdDate = outreach.CreatedDate;
                info.lastModifiedDate = outreach.LastModifiedDate;
                info.status = outreach.Status__c;
                info.productType = outreach.Product_Type__c;
                outreachList.add(info);
            }
        } catch (Exception e) {
            Logger.error('Error retrieving outreaches for policy: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error retrieving outreach records: ' + e.getMessage());
        }

        return outreachList;
    }
}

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
                OwnerId,
                VRNA__Account__c,
                VRNA__Account__r.Name,
                VRNA__Account__r.VRNA__Email__c,
                VRNA__Primary_Producer__c,
                VRNA__Account_Manager__c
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

        // Set owner: Primary Producer, else Account Manager, else Policy Owner (so form link/agent is always the right rep).
        if (policy.VRNA__Primary_Producer__c != null) {
            newOutreach.OwnerId = policy.VRNA__Primary_Producer__c;
        } else if (policy.VRNA__Account_Manager__c != null) {
            newOutreach.OwnerId = policy.VRNA__Account_Manager__c;
        } else {
            newOutreach.OwnerId = policy.OwnerId;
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
        /** @description Outreach url */
        @AuraEnabled
        public String outreachUrl;
        /** @description Contact name */
        @AuraEnabled
        public String contactName;
        /** @description Contact email */
        @AuraEnabled
        public String contactEmail;
        /** @description Created by id */
        @AuraEnabled
        public Id createdById;
        /** @description Created by name */
        @AuraEnabled
        public String createdByName;
        /** @description Created date */
        @AuraEnabled
        public DateTime createdDate;
        /** @description Status */
        @AuraEnabled
        public String status;
        /** @description Product type */
        @AuraEnabled
        public String productType;
        /** @description Last modified date */
        @AuraEnabled
        public DateTime lastModifiedDate;
        /** @description First email sent date */
        @AuraEnabled
        public DateTime firstEmailSentDate;
        /** @description Last reminder sent date */
        @AuraEnabled
        public DateTime lastReminderSentDate;
        /** All email sent dates in chronological order (first = intake sent, rest = reminders) for activity timeline */
        @AuraEnabled
        public List<DateTime> emailSentDates;
        /** True if the first email (intake send) for this outreach was opened (IsOpened). */
        @AuraEnabled
        public Boolean firstEmailOpened;
        /** When the first email was (last) opened; used for activity timeline. */
        @AuraEnabled
        public DateTime firstEmailOpenedDate;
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
            List<Outreach__c> outreaches = new OutreachQueryHelper().queryByPolicy(policyId);

            Map<String, EmailDateInfo> emailDatesByPolicyContact = getEmailDatesByPolicyAndContact(outreaches);

            for (Outreach__c outreach : outreaches) {
                OutreachInfo info = new OutreachInfo();
                info.id = outreach.Id;
                info.name = outreach.Name;
                info.outreachUrl = outreach.Outreach_URL__c;
                info.contactName = String.isNotBlank(outreach.Contact__r?.Name)
                    ? outreach.Contact__r.Name
                    : (String.isNotBlank(outreach.Account__r?.Name) ? outreach.Account__r.Name : null);
                if (info.contactName == null) {
                    info.contactName = 'Customer';
                }
                info.contactEmail = outreach.Contact__r?.Email;
                info.createdById = outreach.CreatedById;
                info.createdByName = outreach.CreatedBy?.Name;
                info.createdDate = outreach.CreatedDate;
                info.lastModifiedDate = outreach.LastModifiedDate;
                String key = buildPolicyEmailKey(outreach.Policy__c, outreach.Contact__r?.Email);
                EmailDateInfo emailDates = emailDatesByPolicyContact.get(key);
                if (emailDates != null) {
                    info.firstEmailSentDate = emailDates.firstEmailSentDate;
                    info.lastReminderSentDate = emailDates.lastReminderSentDate;
                    info.emailSentDates = emailDates.allSentDates;
                    info.firstEmailOpened = emailDates.firstEmailOpened == true;
                    info.firstEmailOpenedDate = emailDates.firstEmailOpenedDate;
                }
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

    /**
     * @description Sends a reminder email (same template and link as first email). Tracked via email activities only.
     */
    @AuraEnabled
    public static void sendReminderEmail(Id outreachId) {
        RI_Outreach_EmailLinkToClient.sendReminderEmail(outreachId);
    }

    private static String buildPolicyContactKey(Id policyId, Id contactId) {
        return (policyId != null ? String.valueOf(policyId) : '') +
            '_' +
            (contactId != null ? String.valueOf(contactId) : '');
    }

    private static String buildPolicyEmailKey(Id policyId, String contactEmail) {
        String email = (contactEmail != null && contactEmail.length() > 0) ? contactEmail.toLowerCase().trim() : '';
        return (policyId != null ? String.valueOf(policyId) : '') + '_' + email;
    }

    /**
     * @description Derives first email sent, last reminder, and first-email opened from EmailMessage.
     *              Emails are sent with whatId=Outreach.Id so RelatedToId is Outreach; we query both Policy and Outreach.
     *              Sent = first email; Opened = first email's IsOpened; Last Reminded = latest send when count >= 2.
     */
    private static Map<String, EmailDateInfo> getEmailDatesByPolicyAndContact(List<Outreach__c> outreaches) {
        Map<String, EmailDateInfo> result = new Map<String, EmailDateInfo>();
        Set<Id> policyIds = new Set<Id>();
        Set<Id> outreachIds = new Set<Id>();
        Map<Id, String> outreachIdToKey = new Map<Id, String>();
        for (Outreach__c o : outreaches) {
            if (o.Policy__c != null) {
                policyIds.add(o.Policy__c);
            }
            outreachIds.add(o.Id);
            outreachIdToKey.put(
                o.Id,
                buildPolicyEmailKey(o.Policy__c, o.Contact__r != null ? o.Contact__r.Email : null)
            );
        }
        if (policyIds.isEmpty() && outreachIds.isEmpty()) {
            return result;
        }
        if (!Schema.sObjectType.EmailMessage.isAccessible()) {
            return result;
        }
        Set<Id> relatedIds = new Set<Id>();
        relatedIds.addAll(policyIds);
        relatedIds.addAll(outreachIds);
        List<EmailMessage> messages = [
            SELECT Id, RelatedToId, ToAddress, MessageDate, CreatedDate, IsOpened, FirstOpenedDate
            FROM EmailMessage
            WHERE RelatedToId IN :relatedIds
            ORDER BY CreatedDate ASC
        ];
        Map<String, List<DateTime>> datesByKey = new Map<String, List<DateTime>>();
        Map<String, Boolean> firstOpenedByKey = new Map<String, Boolean>();
        Map<String, DateTime> firstEmailOpenedDateByKey = new Map<String, DateTime>();
        for (EmailMessage em : messages) {
            String key;
            if (outreachIdToKey.containsKey(em.RelatedToId)) {
                key = outreachIdToKey.get(em.RelatedToId);
            } else {
                String toAddr = (em.ToAddress != null &&
                    em.ToAddress.length() > 0)
                    ? em.ToAddress.toLowerCase().trim()
                    : '';
                key = (em.RelatedToId != null ? String.valueOf(em.RelatedToId) : '') + '_' + toAddr;
            }
            List<DateTime> dates = datesByKey.get(key);
            if (dates == null) {
                dates = new List<DateTime>();
                datesByKey.put(key, dates);
            }
            if (dates.isEmpty()) {
                firstOpenedByKey.put(key, em.IsOpened == true);
                firstEmailOpenedDateByKey.put(key, em.FirstOpenedDate);
            }
            DateTime msgDate = em.MessageDate != null ? em.MessageDate : em.CreatedDate;
            if (msgDate != null) {
                dates.add(msgDate);
            }
        }
        for (String key : datesByKey.keySet()) {
            List<DateTime> dates = datesByKey.get(key);
            if (dates.isEmpty()) {
                continue;
            }
            EmailDateInfo info = new EmailDateInfo();
            info.firstEmailSentDate = dates[0];
            if (dates.size() > 1) {
                info.lastReminderSentDate = dates[dates.size() - 1];
            }
            info.allSentDates = dates;
            info.firstEmailOpened = firstOpenedByKey.get(key) == true;
            info.firstEmailOpenedDate = firstEmailOpenedDateByKey.get(key);
            result.put(key, info);
        }
        return result;
    }

    private class EmailDateInfo {
        DateTime firstEmailSentDate;
        DateTime lastReminderSentDate;
        List<DateTime> allSentDates;
        Boolean firstEmailOpened;
        DateTime firstEmailOpenedDate;
    }

    /**
     * Runs the outreach query without sharing so that all users who can access a policy
     * can see its outreach records regardless of record ownership
     */
    private without sharing class OutreachQueryHelper {
        List<Outreach__c> queryByPolicy(Id policyId) {
            return [
                SELECT
                    Id,
                    Name,
                    Outreach_URL__c,
                    Contact__c,
                    Contact__r.Name,
                    Contact__r.Email,
                    Account__c,
                    Account__r.Name,
                    Policy__c,
                    CreatedById,
                    CreatedBy.Name,
                    CreatedDate,
                    LastModifiedDate,
                    Status__c,
                    Product_Type__c
                FROM Outreach__c
                WHERE Policy__c = :policyId AND FlowType__c = 'OUTREACH' AND IsRemoved__c = FALSE
                ORDER BY CreatedDate DESC
            ];
        }
    }
}

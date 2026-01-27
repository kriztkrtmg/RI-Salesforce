/**
 * @description Service class for sending document request reminders
 * @author Auto-generated
 * @group Document Management
 */
@SuppressWarnings('PMD.ApexCRUDViolation,PMD.ExcessiveParameterList')
public without sharing class RI_DocumentReminderService {
    private static final String ORG_WIDE_EMAIL = 'donotreply@renegadeinsurance.com';
    private static final String TEMPLATE_NB = 'Document_Request_Reminder_NB';
    private static final String TEMPLATE_RENEWAL = 'Document_Request_Reminder_Renewal';

    /**
     * @description Get reminder information for document items
     * @param parentId Parent record ID (Policy, Account, or Submission)
     * @param parentType Parent object type ('Policy', 'Account', or 'Submission')
     * @param documentType Document type to check (for getting the specific item's reminder/request date)
     * @return ReminderInfo with reminder date and request date
     */
    @AuraEnabled
    public static ReminderInfo getReminderInfo(String parentId, String parentType, String documentType) {
        if (String.isBlank(parentId) || String.isBlank(parentType) || String.isBlank(documentType)) {
            throw new AuraHandledException('Parent ID, parent type, and document type are required');
        }

        try {
            if (!Schema.sObjectType.Document_Item__c.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Document Item records');
            }

            Date today = Date.today();
            DateTime startOfToday = DateTime.newInstance(today.year(), today.month(), today.day(), 0, 0, 0);
            DateTime endOfToday = DateTime.newInstance(today.year(), today.month(), today.day(), 23, 59, 59);

            // First check if ANY document item for this parent was reminded today (regardless of document type)
            Integer itemsRemindedTodayCount = [
                SELECT COUNT()
                FROM Document_Item__c
                WHERE
                    Parent_Record_Id__c = :parentId
                    AND Parent_Object_Type__c = :parentType
                    AND Reminder_Date__c >= :startOfToday
                    AND Reminder_Date__c <= :endOfToday
            ];

            Boolean alreadyRemindedToday = itemsRemindedTodayCount > 0;

            // Get the specific item for this document type to get its reminder/request date for the message
            List<Document_Item__c> items = [
                SELECT Id, Reminder_Date__c, Request_Date__c, Document_Type__c
                FROM Document_Item__c
                WHERE
                    Parent_Record_Id__c = :parentId
                    AND Parent_Object_Type__c = :parentType
                    AND Document_Type__c = :documentType
                ORDER BY Reminder_Date__c DESC NULLS LAST, Request_Date__c DESC NULLS LAST
                LIMIT 1
            ];

            if (items.isEmpty()) {
                throw new AuraHandledException('No document items found');
            }

            Document_Item__c item = items[0];

            ReminderInfo info = new ReminderInfo();
            info.reminderDate = item.Reminder_Date__c;
            info.requestDate = item.Request_Date__c;
            info.documentType = item.Document_Type__c;
            info.alreadyRemindedToday = alreadyRemindedToday;

            return info;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching reminder info: ' + e.getMessage());
        }
    }

    /**
     * @description Send reminder email for a document item
     * @param itemId Document_Item__c ID
     * @return Boolean indicating success
     */
    @AuraEnabled
    public static Boolean sendReminder(Id itemId) {
        if (String.isBlank(itemId)) {
            throw new AuraHandledException('Document item ID is required');
        }

        try {
            if (
                !Schema.sObjectType.Document_Item__c.isAccessible() ||
                !Schema.sObjectType.Document_Item__c.isUpdateable()
            ) {
                throw new AuraHandledException('Insufficient permissions to access or update Document Item records');
            }

            // Get document item with parent information
            Document_Item__c item = [
                SELECT
                    Id,
                    Parent_Record_Id__c,
                    Parent_Object_Type__c,
                    Document_Type__c,
                    Reminder_Date__c,
                    Request_Date__c
                FROM Document_Item__c
                WHERE Id = :itemId
                LIMIT 1
            ];

            if (item.Parent_Object_Type__c != 'Policy') {
                throw new AuraHandledException('Reminders can only be sent for Policy documents');
            }

            // Get contact for the policy
            Contact contact = getContactForPolicy(item.Parent_Record_Id__c);
            if (contact == null || String.isBlank(contact.Email)) {
                throw new AuraHandledException('No contact found with matching email for this policy');
            }

            // Get policy information for template selection
            VRNA__Policy__c policy = getPolicyInfo(item.Parent_Record_Id__c);
            if (policy == null) {
                throw new AuraHandledException('Policy not found');
            }

            // Determine which template to use based on RecordType name
            String templateName = determineTemplate(policy);

            // Get email template
            EmailTemplate template = getEmailTemplate(templateName);
            if (template == null) {
                throw new AuraHandledException('Email template not found: ' + templateName);
            }

            // Get org-wide email address
            OrgWideEmailAddress owea = getOrgWideEmailAddress();
            if (owea == null) {
                throw new AuraHandledException('Org-wide email address not found: ' + ORG_WIDE_EMAIL);
            }

            // Send email
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setOrgWideEmailAddressId(owea.Id);
            email.setTemplateId(template.Id);
            email.setTargetObjectId(contact.Id);
            email.setWhatId(item.Parent_Record_Id__c);
            email.setSaveAsActivity(true);

            Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ email });

            // Update reminder date
            if (Schema.sObjectType.Document_Item__c.isUpdateable()) {
                item.Reminder_Date__c = DateTime.now();
                update item;
            } else {
                throw new AuraHandledException('Insufficient permissions to update Document Item records');
            }

            return true;
        } catch (Exception e) {
            Logger.error('Error sending reminder: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Error sending reminder: ' + e.getMessage());
        }
    }

    /**
     * @description Get contact for policy - primary contact first, then latest created contact
     * @param policyId Policy ID
     * @return Contact or null
     */
    @TestVisible
    private static Contact getContactForPolicy(Id policyId) {
        try {
            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible() || !Schema.sObjectType.Contact.isAccessible()) {
                return null;
            }

            // Get policy with account
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];

            if (policy.VRNA__Account__c == null) {
                return null;
            }

            // Get contact - ordered by IsPrimaryContact__c DESC so primary contact comes first
            List<Contact> contacts = [
                SELECT Id, Email, AccountId
                FROM Contact
                WHERE AccountId = :policy.VRNA__Account__c
                ORDER BY IsPrimaryContact__c DESC NULLS LAST, CreatedDate DESC
                LIMIT 1
            ];

            return contacts.isEmpty() ? null : contacts[0];
        } catch (Exception e) {
            Logger.error('Error getting contact for policy: ' + e.getMessage(), e);
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Get policy information including RecordType
     * @param policyId Policy ID
     * @return VRNA__Policy__c with RecordType info
     */
    @TestVisible
    private static VRNA__Policy__c getPolicyInfo(Id policyId) {
        try {
            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                return null;
            }

            VRNA__Policy__c policy = [
                SELECT Id, RecordType.Name, RecordType.DeveloperName
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];
            return policy;
        } catch (Exception e) {
            Logger.error('Error getting policy info: ' + e.getMessage(), e);
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Determine which email template to use based on policy RecordType name
     * @param policy Policy record
     * @return Template developer name
     */
    @TestVisible
    private static String determineTemplate(VRNA__Policy__c policy) {
        // Check if RecordType name contains "Remarket"
        if (String.isNotBlank(policy.RecordType.Name)) {
            String recordTypeName = policy.RecordType.Name;
            if (recordTypeName.containsIgnoreCase('Remarket')) {
                return TEMPLATE_RENEWAL;
            }

            // Check if RecordType name contains "Prospective" or "Written"
            if (recordTypeName.containsIgnoreCase('Prospective') || recordTypeName.containsIgnoreCase('Written')) {
                return TEMPLATE_NB;
            }
        }

        // Default to NB template
        return TEMPLATE_NB;
    }

    /**
     * @description Get email template by developer name
     * @param developerName Template developer name
     * @return EmailTemplate or null
     */
    @TestVisible
    private static EmailTemplate getEmailTemplate(String developerName) {
        try {
            // if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
            //     return null;
            // }

            List<EmailTemplate> templates = [
                SELECT Id, DeveloperName
                FROM EmailTemplate
                WHERE DeveloperName = :developerName AND IsActive = TRUE
                LIMIT 1
            ];

            return templates.isEmpty() ? null : templates[0];
        } catch (Exception e) {
            Logger.error('Error getting email template: ' + e.getMessage(), e);
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Get org-wide email address
     * @return OrgWideEmailAddress or null
     */
    @TestVisible
    private static OrgWideEmailAddress getOrgWideEmailAddress() {
        try {
            // if (!Schema.sObjectType.OrgWideEmailAddress.isAccessible()) {
            //     return null;
            // }

            List<OrgWideEmailAddress> addresses = [
                SELECT Id, Address
                FROM OrgWideEmailAddress
                WHERE Address = :ORG_WIDE_EMAIL AND IsVerified = TRUE
                LIMIT 1
            ];

            return addresses.isEmpty() ? null : addresses[0];
        } catch (Exception e) {
            Logger.error('Error getting org-wide email address: ' + e.getMessage(), e);
            Logger.saveLog();
            return null;
        }
    }

    /**
     * @description Wrapper class for reminder information
     */
    public class ReminderInfo {
        @AuraEnabled
        public DateTime reminderDate;
        @AuraEnabled
        public DateTime requestDate;
        @AuraEnabled
        public String documentType;
        @AuraEnabled
        public Boolean alreadyRemindedToday;
    }
}

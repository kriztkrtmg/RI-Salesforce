/**
 * @description       : Service class for handling portal email operations
 * @author            : Kishan
 * @group             : Policy Pipeline
 * @last modified on  : 09-24-2025
 * @last modified by  : Kishan
 **/

public without sharing class RI_PortalEmailService {
    /**
     * @description Gets all email-related data for portal link sending
     * @param accountIds List of account IDs
     * @return PortalEmailData containing all necessary data
     */
    public static PortalEmailData getPortalEmailData(List<Id> accountIds) {
        // Validate all required permissions upfront
        validateRequiredPermissions();

        PortalEmailData emailData = new PortalEmailData();

        // Get all data (permissions already validated)
        emailData.updatedAccounts = getAccounts(accountIds);
        emailData.accountToContactMap = getContactsWithEmails(accountIds);
        emailData.allAccountContacts = getAllContacts(accountIds);
        emailData.emailTemplate = getEmailTemplate();
        emailData.sender = getOrgWideEmailAddress();

        return emailData;
    }

    /**
     * @description Validates all required CRUD permissions upfront
     */
    private static void validateRequiredPermissions() {
        List<String> permissionErrors = new List<String>();

        if (!Schema.sObjectType.Account.isAccessible()) {
            permissionErrors.add('Account read access');
        }
        if (!Schema.sObjectType.Account.isUpdateable()) {
            permissionErrors.add('Account update access');
        }
        if (!Schema.sObjectType.Contact.isAccessible()) {
            permissionErrors.add('Contact read access');
        }

        if (!permissionErrors.isEmpty()) {
            throw new AuraHandledException('Insufficient permissions: ' + String.join(permissionErrors, ', '));
        }
    }

    /**
     * @description Gets accounts (permissions already validated)
     * @param accountIds List of account IDs
     * @return List of Account records
     */
    private static List<Account> getAccounts(List<Id> accountIds) {
        return [
            SELECT Id, Insured_App_Link__c
            FROM Account
            WHERE Id IN :accountIds
        ];
    }

    /**
     * @description Gets contacts with emails (permissions already validated)
     * @param accountIds List of account IDs
     * @return Map of account ID to contact
     */
    private static Map<Id, Contact> getContactsWithEmails(List<Id> accountIds) {
        Map<Id, Contact> accountToContactMap = new Map<Id, Contact>();
        for (Contact c : [
            SELECT Id, Email, AccountId
            FROM Contact
            WHERE AccountId IN :accountIds AND Email != NULL
        ]) {
            if (!accountToContactMap.containsKey(c.AccountId)) {
                accountToContactMap.put(c.AccountId, c);
            }
        }
        return accountToContactMap;
    }

    /**
     * @description Gets all contacts (permissions already validated)
     * @param accountIds List of account IDs
     * @return Map of account ID to list of contacts
     */
    private static Map<Id, List<Contact>> getAllContacts(List<Id> accountIds) {
        Map<Id, List<Contact>> allAccountContacts = new Map<Id, List<Contact>>();
        for (Contact c : [
            SELECT Id, Email, AccountId, FirstName, LastName
            FROM Contact
            WHERE AccountId IN :accountIds
        ]) {
            if (!allAccountContacts.containsKey(c.AccountId)) {
                allAccountContacts.put(c.AccountId, new List<Contact>());
            }
            allAccountContacts.get(c.AccountId).add(c);
        }
        return allAccountContacts;
    }

    /**
     * @description Gets email template (permissions already validated)
     * @return EmailTemplate or null
     */
    @SuppressWarnings(
        'PMD.ApexCRUDViolation'
    ) // These are admin-only metadata objects. Suppressing CRUD violation warning.
    private static EmailTemplate getEmailTemplate() {
        List<EmailTemplate> emailTemplates = [
            SELECT Id
            FROM EmailTemplate
            WHERE DeveloperName = 'Insured_Send_App_Login_Details' AND IsActive = TRUE
            LIMIT 1
        ];
        return emailTemplates.isEmpty() ? null : emailTemplates[0];
    }

    /**
     * @description Gets org-wide email address (permissions already validated)
     * @return OrgWideEmailAddress or null
     */
    @SuppressWarnings(
        'PMD.ApexCRUDViolation'
    ) // These are admin-only metadata objects. Suppressing CRUD violation warning.
    private static OrgWideEmailAddress getOrgWideEmailAddress() {
        List<OrgWideEmailAddress> orgWideEmails = [
            SELECT Id, Address
            FROM OrgWideEmailAddress
            WHERE Address = 'donotreply@renegadeinsurance.com' AND IsVerified = TRUE
            LIMIT 1
        ];
        return orgWideEmails.isEmpty() ? null : orgWideEmails[0];
    }

    /**
     * @description Determines if email should be sent for an account
     * @param acc Account record
     * @param accountToContactMap Map of account to contact
     * @param emailData PortalEmailData containing template and sender info
     * @return Boolean indicating if email should be sent
     */
    public static Boolean shouldSendEmail(
        Account acc,
        Map<Id, Contact> accountToContactMap,
        PortalEmailData emailData
    ) {
        return acc.Insured_App_Link__c != null &&
            accountToContactMap.containsKey(acc.Id) &&
            emailData.emailTemplate != null &&
            emailData.sender != null;
    }

    /**
     * @description Gets the reason why email sending failed for an account
     * @param acc Account record
     * @param emailData PortalEmailData containing all necessary data
     * @return String reason for failure
     */
    public static String getFailureReason(Account acc, PortalEmailData emailData) {
        if (acc.Insured_App_Link__c == null) {
            return 'No insured app link available';
        }

        // Check if there are any contacts for this account
        if (!emailData.allAccountContacts.containsKey(acc.Id) || emailData.allAccountContacts.get(acc.Id).isEmpty()) {
            return 'No contact found for this account';
        }

        // Check if the contact has an email address
        if (!emailData.accountToContactMap.containsKey(acc.Id)) {
            return 'No valid email address found for contact';
        }

        if (emailData.emailTemplate == null) {
            return 'Email template not found or inactive';
        }
        if (emailData.sender == null) {
            return 'Organization-wide email address not configured';
        }
        return 'Unknown reason';
    }

    /**
     * @description Creates an email message for portal link
     * @param acc Account record
     * @param receiver Contact record
     * @param emailData PortalEmailData containing template and sender info
     * @return Messaging.SingleEmailMessage
     */
    public static Messaging.SingleEmailMessage createEmailMessage(
        Account acc,
        Contact receiver,
        PortalEmailData emailData
    ) {
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setTemplateId(emailData.emailTemplate.Id);
        email.setTargetObjectId(receiver.Id);
        email.setReplyTo(emailData.sender.Address);
        email.setSaveAsActivity(true);
        email.setWhatId(acc.Id);
        email.setOrgWideEmailAddressId(emailData.sender.Id);
        return email;
    }

    /**
     * @description Sends emails and updates accounts
     * @param emailData PortalEmailData containing emails and accounts to update
     * @param policyResults Map of policy ID to policy result
     * @param result RI_BulkActionResult to update
     */
    public static void sendEmailsAndUpdateAccounts(
        PortalEmailData emailData,
        Map<Id, RI_PolicyResult> policyResults,
        RI_BulkActionResult result
    ) {
        // Send emails
        if (!emailData.emailsToSend.isEmpty()) {
            try {
                Messaging.sendEmail(emailData.emailsToSend);
            } catch (Exception e) {
                result.errors.add('Failed to send emails: ' + e.getMessage());
                markAllPoliciesAsFailed(policyResults, 'Email sending failed: ' + e.getMessage(), result);
            }
        }

        // Update accounts
        if (!emailData.accountsToUpdate.isEmpty()) {
            try {
                update emailData.accountsToUpdate;
            } catch (Exception e) {
                result.errors.add('Failed to update accounts: ' + e.getMessage());
            }
        }
    }

    /**
     * @description Marks all successful policies as failed due to email sending error
     * @param policyResults Map of policy ID to policy result
     * @param errorMessage Error message to set
     * @param result RI_BulkActionResult to update
     */
    private static void markAllPoliciesAsFailed(
        Map<Id, RI_PolicyResult> policyResults,
        String errorMessage,
        RI_BulkActionResult result
    ) {
        for (RI_PolicyResult policyResult : policyResults.values()) {
            if (policyResult.success) {
                policyResult.success = false;
                policyResult.errorMessage = errorMessage;
                policyResult.reason = 'Email delivery failed';
                result.successful--;
                result.failed++;
            }
        }
    }

    /**
     * @description Wrapper class to hold all email-related data
     */
    public class PortalEmailData {
        public List<Account> updatedAccounts;
        public Map<Id, Contact> accountToContactMap;
        public Map<Id, List<Contact>> allAccountContacts;
        public EmailTemplate emailTemplate;
        public OrgWideEmailAddress sender;
        public List<Messaging.SingleEmailMessage> emailsToSend;
        public List<Account> accountsToUpdate;

        /**
         * @description Default constructor for PortalEmailData
         */
        public PortalEmailData() {
            this.emailsToSend = new List<Messaging.SingleEmailMessage>();
            this.accountsToUpdate = new List<Account>();
        }
    }
}

/**
 * @description Controller class for Customer Portal Invite component
 * Retrieves email message information for customer portal invitations
 */
public with sharing class RI_CustomerPortalInviteController {
    /**
     * @description Ensures the Customer Portal link exists on the Account by generating it if missing.
     * Call this when displaying the invite card so the link is available before the first email is sent.
     * @param accountId The Account ID to generate the portal link for
     */
    @AuraEnabled
    public static void ensurePortalLink(Id accountId) {
        if (accountId == null) {
            return;
        }
        RI_Account_SetInsuredUrl.setInsuredUrl(new List<Id>{ accountId });
    }

    /**
     * @description Get the latest email message for customer portal invitation
     * @param accountId The Account ID to query email messages for
     * @return EmailInviteInfo wrapper with email status and date
     */
    @AuraEnabled(cacheable=true)
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static EmailInviteInfo getCustomerPortalInviteInfo(Id accountId) {
        try {
            if (accountId == null) {
                return new EmailInviteInfo();
            }

            List<EmailMessage> emailMessages = queryEmailMessages(accountId);

            if (emailMessages.isEmpty()) {
                return new EmailInviteInfo();
            }

            EmailMessage latestEmail = findLatestPortalInviteEmail(emailMessages);

            if (latestEmail == null) {
                return new EmailInviteInfo();
            }

            return buildEmailInviteInfo(latestEmail);
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching customer portal invite info: ' + e.getMessage());
        }
    }

    /**
     * @description Query email messages for the given account
     * @param accountId The Account ID to query email messages for
     * @return List of EmailMessage records
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static List<EmailMessage> queryEmailMessages(Id accountId) {
        return [
            SELECT Id, Status, MessageDate, FirstOpenedDate, CreatedDate, Subject, HtmlBody
            FROM EmailMessage
            WHERE RelatedToId = :accountId AND Status IN ('0', '1', '2', '3', '4', '5')
            ORDER BY CreatedDate DESC
            LIMIT 10
        ];
    }

    /**
     * @description Find the most recent customer portal invite email from the list
     * @param emailMessages List of email messages to search through
     * @return EmailMessage The latest portal invite email or null if not found
     */
    private static EmailMessage findLatestPortalInviteEmail(List<EmailMessage> emailMessages) {
        for (EmailMessage em : emailMessages) {
            if (isValidEmail(em) && isPortalInviteEmail(em)) {
                return em;
            }
        }

        // If no matching email found, use the most recent one with HtmlBody
        for (EmailMessage em : emailMessages) {
            if (em.HtmlBody != null) {
                return em;
            }
        }

        return null;
    }

    /**
     * @description Check if email has valid content
     * @param em EmailMessage to validate
     * @return Boolean true if email has HtmlBody
     */
    private static Boolean isValidEmail(EmailMessage em) {
        return em.HtmlBody != null;
    }

    /**
     * @description Check if email is a customer portal invite based on subject keywords
     * @param em EmailMessage to check
     * @return Boolean true if email subject contains portal invite keywords
     */
    private static Boolean isPortalInviteEmail(EmailMessage em) {
        if (em.Subject == null) {
            return false;
        }

        return em.Subject.containsIgnoreCase('app') ||
            em.Subject.containsIgnoreCase('login') ||
            em.Subject.containsIgnoreCase('portal') ||
            em.Subject.containsIgnoreCase('insured');
    }

    /**
     * @description Build EmailInviteInfo wrapper from EmailMessage
     * @param latestEmail The EmailMessage to build info from
     * @return EmailInviteInfo wrapper with populated data
     */
    private static EmailInviteInfo buildEmailInviteInfo(EmailMessage latestEmail) {
        EmailInviteInfo info = new EmailInviteInfo();
        info.wasSent = true;
        info.sentDate = latestEmail.MessageDate != null ? latestEmail.MessageDate : latestEmail.CreatedDate;
        info.wasOpened = latestEmail.FirstOpenedDate != null;
        info.openedDate = latestEmail.FirstOpenedDate;
        info.status = latestEmail.Status;
        return info;
    }

    /**
     * @description Wrapper class for email invite information
     */
    public class EmailInviteInfo {
        /**
         * @description Indicates if email was sent
         */
        @AuraEnabled
        public Boolean wasSent { get; set; }

        /**
         * @description Date when email was sent
         */
        @AuraEnabled
        public DateTime sentDate { get; set; }

        /**
         * @description Indicates if email was opened by recipient
         */
        @AuraEnabled
        public Boolean wasOpened { get; set; }

        /**
         * @description Date when email was first opened
         */
        @AuraEnabled
        public DateTime openedDate { get; set; }

        /**
         * @description Email status code
         */
        @AuraEnabled
        public String status { get; set; }

        /**
         * @description Constructor to initialize default values
         */
        public EmailInviteInfo() {
            this.wasSent = false;
            this.wasOpened = false;
        }
    }
}

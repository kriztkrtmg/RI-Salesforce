public with sharing class RI_CustomerPortalInviteController {
    /**
     * Get the latest email message for customer portal invitation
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

            // Query the latest email message for this account
            // We filter by RelatedToId (Account) and look for emails that were sent
            // The flow logs emails with the Account as the related record
            List<EmailMessage> emailMessages = [
                SELECT Id, Status, MessageDate, FirstOpenedDate, CreatedDate, Subject, HtmlBody
                FROM EmailMessage
                WHERE RelatedToId = :accountId AND Status IN ('0', '1', '2', '3', '4', '5')
                ORDER BY CreatedDate DESC
                LIMIT 10
            ];

            if (emailMessages.isEmpty()) {
                return new EmailInviteInfo();
            }

            // Find the most recent email that matches our customer portal invite templates
            // by checking if the subject or body contains relevant keywords
            EmailMessage latestEmail = null;
            for (EmailMessage em : emailMessages) {
                // Skip emails without HtmlBody
                if (em.HtmlBody == null) {
                    continue;
                }

                // Check if this is a customer portal invite email
                // You can customize this logic based on your email template subject/content
                if (
                    em.Subject != null &&
                    (em.Subject.containsIgnoreCase('app') ||
                    em.Subject.containsIgnoreCase('login') ||
                    em.Subject.containsIgnoreCase('portal') ||
                    em.Subject.containsIgnoreCase('insured'))
                ) {
                    latestEmail = em;
                    break;
                }
            }

            // If no matching email found, use the most recent one
            if (latestEmail == null && !emailMessages.isEmpty()) {
                latestEmail = emailMessages[0];
            }

            if (latestEmail == null) {
                return new EmailInviteInfo();
            }

            EmailInviteInfo info = new EmailInviteInfo();
            info.wasSent = true;
            info.sentDate = latestEmail.MessageDate != null ? latestEmail.MessageDate : latestEmail.CreatedDate;
            info.wasOpened = latestEmail.FirstOpenedDate != null;
            info.openedDate = latestEmail.FirstOpenedDate;
            info.status = latestEmail.Status;

            return info;
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching customer portal invite info: ' + e.getMessage());
        }
    }

    /**
     * Wrapper class for email invite information
     */
    public class EmailInviteInfo {
        @AuraEnabled
        public Boolean wasSent { get; set; }
        @AuraEnabled
        public DateTime sentDate { get; set; }
        @AuraEnabled
        public Boolean wasOpened { get; set; }
        @AuraEnabled
        public DateTime openedDate { get; set; }
        @AuraEnabled
        public String status { get; set; }

        public EmailInviteInfo() {
            this.wasSent = false;
            this.wasOpened = false;
        }
    }
}

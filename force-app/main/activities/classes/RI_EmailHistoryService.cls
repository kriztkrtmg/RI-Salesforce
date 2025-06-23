/**
 * @description       : Service class for email history operations. Handles recent email retrieval.
 * @author            : Arijeet
 * @group             : Email Management
 * @last modified on  : 06-23-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_EmailHistoryService {

    /**
     * @description : Fetches recent EmailMessage records linked to the given record (e.g., Policy) via RelatedToId.
     *                Returns the 5 most recent emails, ordered by MessageDate descending.
     *                Used for displaying a timeline of recent emails in the LWC.
     * @param recordId The Id of the record (e.g., Policy) to fetch emails for.
     * @return List<EmailMessage> - List of recent EmailMessage records.
     * @throws AuraHandledException if the user does not have access to EmailMessage records.
     */
    @AuraEnabled(cacheable=true)
    public static List<EmailMessage> getRecentEmailsForRecord(Id recordId) {
        if (recordId == null) {
            return new List<EmailMessage>();
        }

        if (!Schema.sObjectType.EmailMessage.isAccessible()) {
            throw new AuraHandledException('You do not have access to EmailMessage records');
        }

        return getRecentEmails(recordId);
    }

    /**
     * @description : Gets recent emails for a record.
     * @param recordId The record ID to get emails for.
     * @return List<EmailMessage> List of recent email messages.
     */
    private static List<EmailMessage> getRecentEmails(Id recordId) {
        return [
            SELECT Id, Subject, FromAddress, ToAddress, CcAddress, BccAddress,
                   MessageDate, Status, TextBody, HtmlBody, CreatedBy.Name, RelatedToId
            FROM EmailMessage
            WHERE RelatedToId = :recordId
            AND Status != '0'
            ORDER BY MessageDate DESC
            LIMIT 5
        ];
    }
}
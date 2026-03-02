/**
 * @description Invocable class for sending grouped email notifications for Request records
 *              Groups requests by Owner and sends one email per owner with a table of their requests
 * @author Christopher
 * @date 2026-01-26
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_RequestGroupedEmailService {
    public static final String ORG_WIDE_EMAIL_DISPLAY_NAME = 'Renegade Insurance';
    public static final String EMAIL_SUBJECT = 'Action Required: Pending Item Awaiting Your Attention';

    /**
     * @description Invocable method called from Flow to send grouped emails
     *              Groups requests by Owner and sends one consolidated email per owner
     * @param requestIdLists List of Request__c ID collections from Flow
     */
    @InvocableMethod(
        label='Send Grouped Request Emails'
        description='Groups requests by owner and sends one email per owner with all their requests in a table'
    )
    public static void sendGroupedEmails(List<List<Id>> requestIdLists) {
        try {
            // Flatten the ID list (Flow passes List<List<Id>>)
            Set<Id> allRequestIds = flattenRequestIdLists(requestIdLists);

            if (allRequestIds.isEmpty()) {
                Logger.info('No request IDs to process');
                return;
            }

            // Query requests with all needed fields
            List<Request__c> allRequests = queryRequests(allRequestIds);

            if (allRequests.isEmpty()) {
                Logger.info('No requests found for the provided IDs');
                return;
            }

            Logger.info('Processing ' + allRequests.size() + ' requests for grouped emails');

            // Step 1: Group requests by Carrier Operations Team Members
            Map<Id, List<Request__c>> ownerToRequests = groupRequestsByOwner(allRequests);
            Logger.info('Grouped into ' + ownerToRequests.size() + ' unique owners');

            // Step 2: Get Carrier Operations Team Members details (for email and name)
            Set<Id> ownerIds = ownerToRequests.keySet();
            Map<Id, User> ownerMap = getOwnerDetails(ownerIds);

            // Step 3: Get Org-Wide Email Address
            OrgWideEmailAddress owea = getOrgWideEmailAddress();
            if (owea == null) {
                Logger.warn('Org-Wide Email Address not found: ' + ORG_WIDE_EMAIL_DISPLAY_NAME);
                return;
            }

            // Step 4: Build and send emails
            List<Messaging.SingleEmailMessage> emails = buildEmails(ownerToRequests, ownerMap, owea);

            if (!emails.isEmpty()) {
                Messaging.SendEmailResult[] results = Messaging.sendEmail(emails);
                logEmailResults(results);
            }
        } catch (Exception e) {
            Logger.error('Error in sendGroupedEmails: ' + e.getMessage(), e);
        }
    }

    /**
     * @description Flattens the nested ID list from Flow into a single Set
     * @param requestIdLists Nested ID list from Flow
     * @return Set<Id> Set of all request IDs
     */
    private static Set<Id> flattenRequestIdLists(List<List<Id>> requestIdLists) {
        Set<Id> allIds = new Set<Id>();
        for (List<Id> idList : requestIdLists) {
            if (idList != null) {
                for (Id reqId : idList) {
                    if (reqId != null) {
                        allIds.add(reqId);
                    }
                }
            }
        }
        return allIds;
    }

    /**
     * @description Queries Request records with all needed fields
     * @param requestIds Set of request IDs to query
     * @return List<Request__c> Requests with all needed fields
     */
    private static List<Request__c> queryRequests(Set<Id> requestIds) {
        return [
            SELECT
                Id,
                Name,
                OwnerId,
                Carrier_Name__c,
                Carrier_Name__r.Name,
                Agent__c,
                Agent__r.Name,
                Carrier_Appointment_Status__c
            FROM Request__c
            WHERE Id IN :requestIds
        ];
    }

    /**
     * @description Groups requests by OwnerId lookup field
     * @param requests List of requests to group
     * @return Map<Id, List<Request__c>> Map of Owner ID to their requests
     */
    private static Map<Id, List<Request__c>> groupRequestsByOwner(List<Request__c> requests) {
        Map<Id, List<Request__c>> ownerToRequests = new Map<Id, List<Request__c>>();

        for (Request__c req : requests) {
            if (!ownerToRequests.containsKey(req.OwnerId)) {
                ownerToRequests.put(req.OwnerId, new List<Request__c>());
            }
            ownerToRequests.get(req.OwnerId).add(req);
        }
        return ownerToRequests;
    }

    /**
     * @description Retrieves Owner details for email sending
     * @param ownerIds Set of Owner IDs
     * @return Map<Id, User> Map of Owner ID to User record
     */
    private static Map<Id, User> getOwnerDetails(Set<Id> ownerIds) {
        return new Map<Id, User>(
            [
                SELECT Id, Name, FirstName, Email
                FROM User
                WHERE Id IN :ownerIds AND IsActive = TRUE AND Email != NULL
            ]
        );
    }

    /**
     * @description Retrieves the Org-Wide Email Address for sending
     * @return OrgWideEmailAddress The org-wide email address record
     */
    @TestVisible
    private static OrgWideEmailAddress getOrgWideEmailAddress() {
        if (Test.isRunningTest()) {
            String keyPrefix = OrgWideEmailAddress.SObjectType.getDescribe(SObjectDescribeOptions.DEFERRED)
                .getKeyPrefix();
            Id fakeId = keyPrefix + '0'.repeat(15 - keyPrefix.length());
            return new OrgWideEmailAddress(
                Id = fakeId,
                Address = 'donotreply@renegadeinsurance.com',
                DisplayName = ORG_WIDE_EMAIL_DISPLAY_NAME
            );
        }
        List<OrgWideEmailAddress> oweaList = [
            SELECT Id, Address, DisplayName
            FROM OrgWideEmailAddress
            WHERE DisplayName = :ORG_WIDE_EMAIL_DISPLAY_NAME
            LIMIT 1
        ];
        return oweaList.isEmpty() ? null : oweaList[0];
    }

    /**
     * @description Builds email messages for each Carrier Operations Team Member
     * @param ownerToRequests Map of Carrier Operations Team Members ID to their requests
     * @param ownerMap Map of Carrier Operations Team Members ID to User record
     * @param owea Org-Wide Email Address
     * @return List<Messaging.SingleEmailMessage> List of prepared email messages
     */
    public static List<Messaging.SingleEmailMessage> buildEmails(
        Map<Id, List<Request__c>> ownerToRequests,
        Map<Id, User> ownerMap,
        OrgWideEmailAddress owea
    ) {
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

        for (Id ownerId : ownerToRequests.keySet()) {
            User owner = ownerMap.get(ownerId);
            if (owner == null) {
                Logger.warn('Carrier Operations Team Member not found or inactive for ID: ' + ownerId);
                continue;
            }

            List<Request__c> ownerRequests = ownerToRequests.get(ownerId);
            String htmlBody = buildEmailHtmlBody(owner, ownerRequests);

            // Create email message
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setToAddresses(new List<String>{ owner.Email });
            email.setSubject(EMAIL_SUBJECT);
            email.setHtmlBody(htmlBody);
            email.setOrgWideEmailAddressId(owea.Id);
            email.setSaveAsActivity(false);

            emails.add(email);
            Logger.info(
                'Prepared email for Carrier Operations Team Member: ' +
                    owner.Name +
                    ' with ' +
                    ownerRequests.size() +
                    ' requests'
            );
        }

        return emails;
    }

    /**
     * @description Builds the HTML email body with a styled table of requests
     * @param owner The User (Owner) receiving the email
     * @param requests List of requests for this owner
     * @return String The complete HTML email body
     */
    public static String buildEmailHtmlBody(User owner, List<Request__c> requests) {
        String baseUrl = URL.getOrgDomainUrl().toExternalForm();
        String tableRows = buildTableRows(requests, baseUrl);

        // Assemble complete HTML
        String html =
            '<html>' +
            '<body style="font-family: Arial, sans-serif; color: #333; line-height: 1.6;">' +
            // Header text
            '<p>Hello ' +
            owner.FirstName +
            ',</p>' +
            // Intro text
            '<p>This is a friendly reminder that there is a pending item requiring your attention.</p>' +
            // Request Details label
            '<p><strong>Request Details:</strong></p>' +
            // Table
            '<table style="border-collapse: collapse; width: 100%; margin: 20px 0; font-size: 14px;">' +
            buildTableHeader() +
            '<tbody>' +
            tableRows +
            '</tbody>' +
            '</table>' +
            // Additional text after table
            '<p>No updates or modifications have been made in the last 14 days. To avoid delays, please review the request and take the necessary action at your earliest convenience.</p>' +
            // Closing text
            '<p>Thank you for your prompt attention.</p>' +
            '</body>' +
            '</html>';

        return html;
    }

    /**
     * @description Builds the table header row
     * @return String HTML for table header
     */
    private static String buildTableHeader() {
        return '<thead>' +
            '<tr style="background-color: #f2f2f2;">' +
            '<th style="padding: 12px; border: 1px solid #ddd; text-align: left;">Request Id</th>' +
            '<th style="padding: 12px; border: 1px solid #ddd; text-align: left;">Carrier Name</th>' +
            '<th style="padding: 12px; border: 1px solid #ddd; text-align: left;">Agent Name</th>' +
            '<th style="padding: 12px; border: 1px solid #ddd; text-align: left;">Current Status</th>' +
            '</tr>' +
            '</thead>';
    }

    /**
     * @description Builds table rows for all requests
     * @param requests List of requests
     * @param baseUrl Base URL for record links
     * @return String Concatenated HTML table rows
     */
    private static String buildTableRows(List<Request__c> requests, String baseUrl) {
        String rows = '';
        Integer rowIndex = 0;

        for (Request__c req : requests) {
            String rowBgColor = Math.mod(rowIndex, 2) == 0 ? '#ffffff' : '#f9f9f9';
            String requestLink = baseUrl + '/' + req.Id;

            rows +=
                '<tr style="background-color: ' +
                rowBgColor +
                ';">' +
                '<td style="padding: 10px; border: 1px solid #ddd;">' +
                '<a href="' +
                requestLink +
                '" style="color: #0070d2; text-decoration: none;">' +
                safeString(req.Name) +
                '</a>' +
                '</td>' +
                '<td style="padding: 10px; border: 1px solid #ddd;">' +
                getCarrierName(req) +
                '</td>' +
                '<td style="padding: 10px; border: 1px solid #ddd;">' +
                getAgentName(req) +
                '</td>' +
                '<td style="padding: 10px; border: 1px solid #ddd;">' +
                safeString(req.Carrier_Appointment_Status__c) +
                '</td>' +
                '</tr>';

            rowIndex++;
        }

        return rows;
    }

    /**
     * @description Safely gets carrier name from request
     * @param req The request record
     * @return String Carrier name or empty string
     */
    private static String getCarrierName(Request__c req) {
        return req.Carrier_Name__c != null && String.isNotBlank(req.Carrier_Name__r.Name)
            ? req.Carrier_Name__r.Name
            : '';
    }

    /**
     * @description Safely gets agent name from request
     * @param req The request record
     * @return String Agent name or empty string
     */
    private static String getAgentName(Request__c req) {
        return req.Agent__c != null && String.isNotBlank(req.Agent__r.Name) ? req.Agent__r.Name : '';
    }

    /**
     * @description Returns empty string if null
     * @param value The string value
     * @return String Safe string value
     */
    private static String safeString(String value) {
        return String.isNotBlank(value) ? value : '';
    }

    /**
     * @description Logs email send results
     * @param results Array of send email results
     */
    private static void logEmailResults(Messaging.SendEmailResult[] results) {
        Integer successCount = 0;
        Integer failCount = 0;

        for (Messaging.SendEmailResult result : results) {
            if (result.isSuccess()) {
                successCount++;
            } else {
                failCount++;
                for (Messaging.SendEmailError error : result.getErrors()) {
                    Logger.error('Email send error: ' + error.getMessage());
                }
            }
        }

        Logger.info('Email send complete - Success: ' + successCount + ', Failed: ' + failCount);
    }
}

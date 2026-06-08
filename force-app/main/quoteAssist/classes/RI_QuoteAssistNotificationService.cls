/**
 * @description Service class for sending Quote Assist notifications (custom notifications + emails).
 *              Handles the following events:
 *              - REQUEST_CREATED: Quote Assist request created → notify all Queue members
 *              - REQUEST_CLAIMED: Quote Assist request claimed (owner changed to user) → notify requester
 *              - POLICY_WRITTEN: Policy status → "New" → notify requester (if not self)
 *              - POLICY_NOT_WRITTEN: Policy status → "Not Written (Not Sold)" → notify requester (if not self)
 *              - QUOTE_ADDED: Proposed carrier added to policy on QA → notify requester (if not self)
 * @author      Ranjan Koirala
 * @date        2026-03-23
 */
@SuppressWarnings('PMD.CognitiveComplexity,PMD.ExcessiveParameterList')
public with sharing class RI_QuoteAssistNotificationService {
    private static final String NOTIFICATION_TYPE_DEVNAME = 'QuoteAssistNotification';
    private static final String ORG_WIDE_EMAIL = 'donotreply@renegadeinsurance.com';
    private static final String QUEUE_DEV_NAME = RI_QuoteAssistPipelineConstants.QUOTE_ASSIST_QUEUE_DEV_NAME;
    @TestVisible
    private static final String QUEUE_ID_PREFIX = '00G';

    private static final String TEMPLATE_REQUEST_CREATED = 'Quote_Assist_Request_Created';
    private static final String TEMPLATE_REQUEST_CLAIMED = 'Quote_Assist_Request_Claimed';
    private static final String TEMPLATE_POLICY_WRITTEN = 'Quote_Assist_Policy_Written';
    private static final String TEMPLATE_POLICY_NOT_WRITTEN = 'Quote_Assist_Policy_Not_Written';
    private static final String TEMPLATE_QUOTE_ADDED = 'Quote_Assist_Quote_Added';

    public static final String STATUS_NEW = 'New';
    public static final String STATUS_NOT_WRITTEN = 'Not Written (Not Sold)';

    public enum NotificationType {
        REQUEST_CREATED,
        REQUEST_CLAIMED,
        POLICY_WRITTEN,
        POLICY_NOT_WRITTEN,
        QUOTE_ADDED
    }

    // =========================================================================
    // Public entry points (called from triggers)
    // =========================================================================

    /**
     * @description Handles Quote Assist record creation and claim events.
     *              Called from the Quote_Assist__c after insert / after update trigger.
     * @param newRecords List of new Quote_Assist__c records
     * @param oldMap Map of old records (null on insert)
     */
    public static void handleQuoteAssistTrigger(List<Quote_Assist__c> newRecords, Map<Id, Quote_Assist__c> oldMap) {
        List<Id> createdIds = new List<Id>();
        List<Id> claimedIds = new List<Id>();

        for (Quote_Assist__c qa : newRecords) {
            if (oldMap == null) {
                createdIds.add(qa.Id);
            } else {
                Quote_Assist__c oldQa = oldMap.get(qa.Id);
                if (qa.OwnerId != oldQa.OwnerId && qa.OwnerId.getSObjectType() != Group.SObjectType) {
                    claimedIds.add(qa.Id);
                }
            }
        }

        if (!createdIds.isEmpty()) {
            sendRequestCreatedNotifications(createdIds);
        }
        if (!claimedIds.isEmpty()) {
            sendRequestClaimedNotifications(claimedIds);
        }
    }

    /**
     * @description Sends notification to the Quote Assist requester for policy events.
     *              Skips if the current user is the requester.
     * @param policyIds The policy IDs
     * @param newStatus The new policy status (null for quote-added events)
     * @param notifType The type of notification (enum name as String)
     */
    @future
    public static void sendRequesterNotifications(List<Id> policyIds, String newStatus, String notifType) {
        try {
            NotificationType eventType = NotificationType.valueOf(notifType);
            CustomNotificationType cachedNotifType = getNotificationType();
            OrgWideEmailAddress cachedOwea = getOrgWideEmail();
            String sfBaseUrl = URL.getOrgDomainURL().toExternalForm();
            Id currentUserId = UserInfo.getUserId();
            String currentUserName = UserInfo.getName();

            // Bulk-query all Quote Assist and Policy records upfront
            Map<Id, Quote_Assist__c> quoteAssistByPolicy = getQuoteAssistsForPolicies(policyIds);
            Map<Id, VRNA__Policy__c> policiesById = getPoliciesWithAccounts(policyIds);
            Map<Id, Proposed_Carrier__c> latestCarrierByPolicy = new Map<Id, Proposed_Carrier__c>();
            if (eventType == NotificationType.QUOTE_ADDED) {
                latestCarrierByPolicy = getLatestProposedCarriers(policyIds);
            }

            for (Id policyId : policyIds) {
                Quote_Assist__c quoteAssist = quoteAssistByPolicy.get(policyId);
                if (quoteAssist == null || quoteAssist.Quote_Assist_Requested_By__c == null) {
                    continue;
                }

                Id requesterId = quoteAssist.Quote_Assist_Requested_By__c;
                if (requesterId == currentUserId) {
                    continue;
                }

                VRNA__Policy__c policy = policiesById.get(policyId);
                if (policy == null) {
                    continue;
                }

                NotificationContext ctx = new NotificationContext();
                ctx.eventType = eventType;
                ctx.recipientIds = new Set<String>{ requesterId };
                ctx.targetId = policyId;
                ctx.quoteAssistType = quoteAssist.Quote_Assist_Type__c;
                ctx.requesterFirstName = quoteAssist.Quote_Assist_Requested_By__r.FirstName;
                ctx.policyName = policy.Name;
                ctx.accountName = policy.VRNA__Account__r != null ? policy.VRNA__Account__r.Name : '';
                ctx.department = policy.VRNA__Department__c;
                ctx.accountId = policy.VRNA__Account__c;
                ctx.newStatus = newStatus;
                ctx.updatedByName = currentUserName;
                ctx.policyUrl = sfBaseUrl + '/' + policyId;

                if (eventType == NotificationType.QUOTE_ADDED) {
                    Proposed_Carrier__c carrier = latestCarrierByPolicy.get(policyId);
                    if (carrier != null) {
                        ctx.carrierName = carrier.Carrier_Name__r != null ? carrier.Carrier_Name__r.Name : '';
                        ctx.premium = formatCurrency(carrier.Premium__c);
                        ctx.quoteStatus = carrier.Status__c;
                    }
                }

                dispatchNotification(ctx, cachedNotifType);
                dispatchEmail(ctx, cachedOwea);
            }
        } catch (Exception e) {
            Logger.error('Error sending Quote Assist notification: ' + e.getMessage(), e);
            Logger.saveLog();
        }
    }

    // =========================================================================
    // Request Created / Claimed (called via @future)
    // =========================================================================

    @future
    private static void sendRequestCreatedNotifications(List<Id> quoteAssistIds) {
        try {
            Set<String> queueMemberIds = getQueueMemberUserIds();
            if (queueMemberIds.isEmpty()) {
                return;
            }

            CustomNotificationType notifType = getNotificationType();
            OrgWideEmailAddress owea = getOrgWideEmail();
            String sfBaseUrl = URL.getOrgDomainURL().toExternalForm();

            // Bulk-query all Quote Assist records and their related policies upfront
            Map<Id, Quote_Assist__c> qaById = getQuoteAssistsWithDetails(quoteAssistIds);
            Set<Id> policyIds = new Set<Id>();
            for (Quote_Assist__c qa : qaById.values()) {
                if (qa.Policy__c != null) {
                    policyIds.add(qa.Policy__c);
                }
            }
            Map<Id, VRNA__Policy__c> policiesById = getPoliciesWithAccounts(new List<Id>(policyIds));

            for (Id quoteAssistId : quoteAssistIds) {
                Quote_Assist__c qa = qaById.get(quoteAssistId);
                if (qa == null) {
                    continue;
                }

                VRNA__Policy__c policy = policiesById.get(qa.Policy__c);

                NotificationContext ctx = new NotificationContext();
                ctx.eventType = NotificationType.REQUEST_CREATED;
                ctx.recipientIds = queueMemberIds;
                ctx.targetId = qa.Policy__c;
                ctx.quoteAssistType = qa.Quote_Assist_Type__c;
                ctx.requesterFirstName = qa.Quote_Assist_Requested_By__r.FirstName;
                ctx.requesterLastName = qa.Quote_Assist_Requested_By__r.LastName;
                ctx.policyName = policy != null ? policy.Name : '';
                ctx.accountName = policy != null && policy.VRNA__Account__r != null ? policy.VRNA__Account__r.Name : '';
                ctx.department = policy != null ? policy.VRNA__Department__c : '';
                ctx.accountId = policy != null ? policy.VRNA__Account__c : null;
                ctx.policyCoverageType = policy != null ? policy.VRNA__Policy_Type__c : '';
                ctx.riskState = policy != null ? policy.VRNA__Policy_Issuing_State_picklist__c : '';
                ctx.turnaroundDate = qa.Turnaround_Date__c;
                ctx.policyUrl = sfBaseUrl + '/' + qa.Policy__c;
                ctx.pipelineUrl = sfBaseUrl + '/lightning/n/Quote_Assist';

                dispatchNotification(ctx, notifType);
                dispatchEmails(ctx, queueMemberIds, owea);
            }
        } catch (Exception e) {
            Logger.error('Error sending request created notification: ' + e.getMessage(), e);
            Logger.saveLog();
        }
    }

    @future
    private static void sendRequestClaimedNotifications(List<Id> quoteAssistIds) {
        try {
            CustomNotificationType notifType = getNotificationType();
            OrgWideEmailAddress owea = getOrgWideEmail();
            String sfBaseUrl = URL.getOrgDomainURL().toExternalForm();

            // Bulk-query all Quote Assist records and their related policies upfront
            Map<Id, Quote_Assist__c> qaById = getQuoteAssistsWithDetails(quoteAssistIds);
            Set<Id> policyIds = new Set<Id>();
            for (Quote_Assist__c qa : qaById.values()) {
                if (qa.Policy__c != null) {
                    policyIds.add(qa.Policy__c);
                }
            }
            Map<Id, VRNA__Policy__c> policiesById = getPoliciesWithAccounts(new List<Id>(policyIds));

            for (Id quoteAssistId : quoteAssistIds) {
                Quote_Assist__c qa = qaById.get(quoteAssistId);
                if (qa == null || qa.Quote_Assist_Requested_By__c == null) {
                    continue;
                }

                VRNA__Policy__c policy = policiesById.get(qa.Policy__c);
                String claimedByName = qa.Owner != null ? qa.Owner.Name : '';

                NotificationContext ctx = new NotificationContext();
                ctx.eventType = NotificationType.REQUEST_CLAIMED;
                ctx.recipientIds = new Set<String>{ qa.Quote_Assist_Requested_By__c };
                ctx.targetId = qa.Policy__c;
                ctx.quoteAssistType = qa.Quote_Assist_Type__c;
                ctx.requesterFirstName = qa.Quote_Assist_Requested_By__r.FirstName;
                ctx.policyName = policy != null ? policy.Name : '';
                ctx.accountName = policy != null && policy.VRNA__Account__r != null ? policy.VRNA__Account__r.Name : '';
                ctx.department = policy != null ? policy.VRNA__Department__c : '';
                ctx.accountId = policy != null ? policy.VRNA__Account__c : null;
                ctx.updatedByName = claimedByName;
                ctx.policyUrl = sfBaseUrl + '/' + qa.Policy__c;

                dispatchNotification(ctx, notifType);
                dispatchEmail(ctx, owea);
            }
        } catch (Exception e) {
            Logger.error('Error sending request claimed notification: ' + e.getMessage(), e);
            Logger.saveLog();
        }
    }

    // =========================================================================
    // Notification context DTO
    // =========================================================================

    @TestVisible
    private class NotificationContext {
        @TestVisible
        NotificationType eventType;
        @TestVisible
        Set<String> recipientIds;
        @TestVisible
        Id targetId;
        @TestVisible
        Id accountId;
        @TestVisible
        String quoteAssistType;
        @TestVisible
        String requesterFirstName;
        @TestVisible
        String requesterLastName;
        @TestVisible
        String policyName;
        @TestVisible
        String accountName;
        @TestVisible
        String department;
        @TestVisible
        String policyCoverageType;
        @TestVisible
        String riskState;
        @TestVisible
        Date turnaroundDate;
        @TestVisible
        String newStatus;
        @TestVisible
        String updatedByName;
        @TestVisible
        String policyUrl;
        @TestVisible
        String pipelineUrl;
        @TestVisible
        String carrierName;
        @TestVisible
        String premium;
        @TestVisible
        String quoteStatus;
    }

    // =========================================================================
    // Dispatch: Custom Notification
    // =========================================================================

    @TestVisible
    private static void dispatchNotification(NotificationContext ctx, CustomNotificationType notifTypeMdt) {
        if (notifTypeMdt == null || ctx.recipientIds == null || ctx.recipientIds.isEmpty()) {
            return;
        }

        // Messaging.CustomNotification.send() rejects the ENTIRE call with
        // "recipientIds must be active to receive a notification" if even one recipient
        // is an inactive User. Strip inactive users here so a single deactivated queue
        // member / requester can't block delivery to everyone else.
        Set<String> activeRecipientIds = filterToActiveRecipients(ctx.recipientIds);
        if (activeRecipientIds.isEmpty()) {
            Logger.warn(
                'Quote Assist notification skipped (' +
                    ctx.eventType +
                    '): no active recipients out of ' +
                    ctx.recipientIds.size() +
                    ' requested. RequestedIds=' +
                    ctx.recipientIds
            );
            Logger.saveLog();
            return;
        }
        if (activeRecipientIds.size() != ctx.recipientIds.size()) {
            Logger.warn(
                'Quote Assist notification (' +
                    ctx.eventType +
                    '): dropped ' +
                    (ctx.recipientIds.size() - activeRecipientIds.size()) +
                    ' inactive recipient(s). Requested=' +
                    ctx.recipientIds +
                    ', active=' +
                    activeRecipientIds
            );
            Logger.saveLog();
        }

        String title;
        String body;

        switch on ctx.eventType {
            when REQUEST_CREATED {
                title = 'New ' + safe(ctx.quoteAssistType) + ' Request Submitted';
                body =
                    safe(ctx.requesterFirstName) +
                    ' ' +
                    safe(ctx.requesterLastName) +
                    ' submitted a ' +
                    safe(ctx.quoteAssistType) +
                    ' request for ' +
                    safe(ctx.accountName) +
                    '. Go to Quote Assist Pipeline and claim the request.';
            }
            when REQUEST_CLAIMED {
                title = safe(ctx.quoteAssistType) + ' Request Claimed';
                body =
                    'Your ' +
                    safe(ctx.quoteAssistType) +
                    ' request for ' +
                    safe(ctx.accountName) +
                    ' has been claimed by ' +
                    safe(ctx.updatedByName) +
                    '.';
            }
            when POLICY_WRITTEN {
                title = safe(ctx.quoteAssistType) + ' Policy - Written';
                body =
                    'Policy ' +
                    safe(ctx.policyName) +
                    ' has been written (sold) by ' +
                    safe(ctx.updatedByName) +
                    '.';
            }
            when POLICY_NOT_WRITTEN {
                title = safe(ctx.quoteAssistType) + ' Policy - Not Written';
                body =
                    'Policy ' +
                    safe(ctx.policyName) +
                    ' has been marked as Not Written (Not Sold) by ' +
                    safe(ctx.updatedByName) +
                    '.';
            }
            when QUOTE_ADDED {
                title = safe(ctx.quoteAssistType) + ' Policy - Quote Added';
                body =
                    'A quote has been added to policy ' +
                    safe(ctx.policyName) +
                    ' by ' +
                    safe(ctx.updatedByName) +
                    '. Carrier: ' +
                    safe(ctx.carrierName) +
                    ', Premium: ' +
                    safe(ctx.premium) +
                    ', Status: ' +
                    safe(ctx.quoteStatus) +
                    '.';
            }
        }

        try {
            Messaging.CustomNotification notif = new Messaging.CustomNotification();
            notif.setTitle(title);
            notif.setBody(body);
            notif.setNotificationTypeId(notifTypeMdt.Id);

            if (ctx.eventType == NotificationType.REQUEST_CREATED) {
                notif.setTargetPageRef('{"type":"standard__navItemPage","attributes":{"apiName":"Quote_Assist"}}');
            } else {
                notif.setTargetId(ctx.targetId);
            }

            notif.send(activeRecipientIds);
        } catch (Exception e) {
            Logger.error('Error sending Quote Assist notification: ' + e.getMessage(), e);
            Logger.saveLog();
            // Swallow - notification send can fail silently
        }
    }

    // =========================================================================
    // Dispatch: Email (single recipient from context)
    // =========================================================================

    @TestVisible
    private static void dispatchEmail(NotificationContext ctx, OrgWideEmailAddress owea) {
        if (owea == null) {
            Logger.error('Quote Assist email skipped: OrgWideEmailAddress not found for ' + ORG_WIDE_EMAIL);
            Logger.saveLog();
            return;
        }

        String templateDevName = getTemplateDevName(ctx.eventType);
        EmailTemplate template = getTemplate(templateDevName);
        if (template == null) {
            Logger.error('Quote Assist email skipped: EmailTemplate not found for ' + templateDevName);
            Logger.saveLog();
            return;
        }

        if (ctx.recipientIds == null || ctx.recipientIds.isEmpty()) {
            return;
        }
        Id recipientId = Id.valueOf(new List<String>(ctx.recipientIds)[0]);
        if (recipientId == null) {
            return;
        }

        Messaging.SingleEmailMessage email = buildEmail(ctx, template, recipientId, owea);
        if (email != null) {
            sendEmails(new List<Messaging.SingleEmailMessage>{ email });
        } else {
            Logger.error(
                'Quote Assist email skipped: buildEmail returned null for template ' +
                    templateDevName +
                    ', recipientId ' +
                    recipientId +
                    ', accountId ' +
                    ctx.accountId
            );
            Logger.saveLog();
        }
    }

    /**
     * @description Dispatches emails to multiple recipients (for queue member notifications).
     *              Renders the template once and reuses the HTML for all recipients.
     * @param ctx Notification context
     * @param recipientIds Set of recipient IDs
     * @param owea OrgWideEmailAddress
     */
    @TestVisible
    private static void dispatchEmails(NotificationContext ctx, Set<String> recipientIds, OrgWideEmailAddress owea) {
        if (owea == null) {
            return;
        }

        String templateDevName = getTemplateDevName(ctx.eventType);
        EmailTemplate template = getTemplate(templateDevName);
        if (template == null) {
            return;
        }

        // Render template once and apply placeholder replacements
        Id firstRecipientId = Id.valueOf(new List<String>(recipientIds)[0]);
        Id whatId = ctx.accountId != null ? ctx.accountId : ctx.targetId;
        String renderedHtml = renderTemplateHtml(template.Id, firstRecipientId, whatId);
        if (String.isBlank(renderedHtml)) {
            return;
        }
        renderedHtml = applyPlaceholders(renderedHtml, ctx);
        String subject = getEmailSubject(ctx);

        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        for (String rid : recipientIds) {
            Id recipientId = Id.valueOf(rid);
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setTargetObjectId(recipientId);
            email.setSubject(subject);
            email.setHtmlBody(renderedHtml);
            email.setOrgWideEmailAddressId(owea.Id);
            email.setSaveAsActivity(false);
            emails.add(email);
        }

        if (!emails.isEmpty()) {
            sendEmails(emails);
        }
    }

    @TestVisible
    private static Messaging.SingleEmailMessage buildEmail(
        NotificationContext ctx,
        EmailTemplate template,
        Id recipientId,
        OrgWideEmailAddress owea
    ) {
        Id whatId = ctx.accountId != null ? ctx.accountId : ctx.targetId;
        String html = renderTemplateHtml(template.Id, recipientId, whatId);
        if (String.isBlank(html)) {
            return null;
        }

        html = applyPlaceholders(html, ctx);
        String subject = getEmailSubject(ctx);

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setTargetObjectId(recipientId);
        email.setSubject(subject);
        email.setHtmlBody(html);
        email.setOrgWideEmailAddressId(owea.Id);
        email.setSaveAsActivity(false);
        return email;
    }

    @TestVisible
    private static String applyPlaceholders(String html, NotificationContext ctx) {
        Map<String, String> replacements = new Map<String, String>{
            '{{RequesterFirstName}}' => safe(ctx.requesterFirstName),
            '{{RequesterLastName}}' => safe(ctx.requesterLastName),
            '{{PolicyName}}' => safe(ctx.policyName),
            '{{AccountName}}' => safe(ctx.accountName),
            '{{Department}}' => safe(ctx.department),
            '{{QuoteAssistType}}' => safe(ctx.quoteAssistType),
            '{{PolicyCoverageType}}' => safe(ctx.policyCoverageType),
            '{{RiskState}}' => safe(ctx.riskState),
            '{{TurnaroundDate}}' => formatDate(ctx.turnaroundDate),
            '{{NewStatus}}' => safe(ctx.newStatus),
            '{{UpdatedBy}}' => safe(ctx.updatedByName),
            '{{ClaimedBy}}' => safe(ctx.updatedByName),
            '{{PolicyUrl}}' => safe(ctx.policyUrl),
            '{{PipelineUrl}}' => safe(ctx.pipelineUrl),
            '{{CarrierName}}' => safe(ctx.carrierName),
            '{{Premium}}' => safe(ctx.premium),
            '{{QuoteStatus}}' => safe(ctx.quoteStatus)
        };
        for (String placeholder : replacements.keySet()) {
            html = html.replace(placeholder, replacements.get(placeholder));
        }
        return html;
    }

    @TestVisible
    private static String getEmailSubject(NotificationContext ctx) {
        switch on ctx.eventType {
            when REQUEST_CREATED {
                return 'New ' + safe(ctx.quoteAssistType) + ' Request Submitted';
            }
            when REQUEST_CLAIMED {
                return safe(ctx.quoteAssistType) + ' Request Claimed - ' + safe(ctx.accountName);
            }
            when POLICY_WRITTEN {
                return 'Policy Written - ' + safe(ctx.policyName);
            }
            when POLICY_NOT_WRITTEN {
                return 'Policy Not Written - ' + safe(ctx.policyName);
            }
            when QUOTE_ADDED {
                return 'Quote Added - ' + safe(ctx.policyName);
            }
            when else {
                return safe(ctx.quoteAssistType) + ' Notification';
            }
        }
    }

    @TestVisible
    private static String getTemplateDevName(NotificationType eventType) {
        switch on eventType {
            when REQUEST_CREATED {
                return TEMPLATE_REQUEST_CREATED;
            }
            when REQUEST_CLAIMED {
                return TEMPLATE_REQUEST_CLAIMED;
            }
            when POLICY_WRITTEN {
                return TEMPLATE_POLICY_WRITTEN;
            }
            when POLICY_NOT_WRITTEN {
                return TEMPLATE_POLICY_NOT_WRITTEN;
            }
            when QUOTE_ADDED {
                return TEMPLATE_QUOTE_ADDED;
            }
            when else {
                return null;
            }
        }
    }

    @TestVisible
    private static void sendEmails(List<Messaging.SingleEmailMessage> emails) {
        try {
            Messaging.sendEmail(emails, false);
        } catch (Exception e) {
            Logger.error('Error sending Quote Assist email: ' + e.getMessage(), e);
            Logger.saveLog();
        }
    }

    // =========================================================================
    // Query helpers
    // =========================================================================

    @TestVisible
    private static String safe(String val) {
        return val != null ? val : '';
    }

    @TestVisible
    private static String formatDate(Date d) {
        if (d == null) {
            return '';
        }
        Integer day = d.day();
        String suffix;
        if (day == 11 || day == 12 || day == 13) {
            suffix = 'th';
        } else if (Math.mod(day, 10) == 1) {
            suffix = 'st';
        } else if (Math.mod(day, 10) == 2) {
            suffix = 'nd';
        } else if (Math.mod(day, 10) == 3) {
            suffix = 'rd';
        } else {
            suffix = 'th';
        }
        String[] months = new List<String>{
            'Jan',
            'Feb',
            'Mar',
            'Apr',
            'May',
            'Jun',
            'Jul',
            'Aug',
            'Sep',
            'Oct',
            'Nov',
            'Dec'
        };
        return day + suffix + ' ' + months[d.month() - 1] + ', ' + d.year();
    }

    @TestVisible
    private static String formatCurrency(Decimal amount) {
        if (amount == null) {
            return '';
        }
        return '$' + amount.setScale(2).format();
    }

    @TestVisible
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Map<Id, Proposed_Carrier__c> getLatestProposedCarriers(List<Id> policyIds) {
        Map<Id, Proposed_Carrier__c> result = new Map<Id, Proposed_Carrier__c>();
        for (Proposed_Carrier__c pc : [
            SELECT Id, Policy__c, Carrier_Name__c, Carrier_Name__r.Name, Premium__c, Status__c
            FROM Proposed_Carrier__c
            WHERE Policy__c IN :policyIds
            WITH SYSTEM_MODE
            ORDER BY CreatedDate DESC
        ]) {
            if (!result.containsKey(pc.Policy__c)) {
                result.put(pc.Policy__c, pc);
            }
        }
        return result;
    }

    @TestVisible
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Map<Id, Quote_Assist__c> getQuoteAssistsForPolicies(List<Id> policyIds) {
        Map<Id, Quote_Assist__c> result = new Map<Id, Quote_Assist__c>();
        for (Quote_Assist__c qa : [
            SELECT
                Id,
                Policy__c,
                Quote_Assist_Type__c,
                Quote_Assist_Requested_By__c,
                Quote_Assist_Requested_By__r.FirstName
            FROM Quote_Assist__c
            WHERE Policy__c IN :policyIds
            WITH SYSTEM_MODE
            ORDER BY CreatedDate DESC
        ]) {
            // Keep only the most recent QA per policy (matching original single-query behavior)
            if (!result.containsKey(qa.Policy__c)) {
                result.put(qa.Policy__c, qa);
            }
        }
        return result;
    }

    @TestVisible
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Map<Id, VRNA__Policy__c> getPoliciesWithAccounts(List<Id> policyIds) {
        return new Map<Id, VRNA__Policy__c>(
            [
                SELECT
                    Id,
                    Name,
                    VRNA__Account__c,
                    VRNA__Account__r.Name,
                    VRNA__Department__c,
                    VRNA__Policy_Type__c,
                    VRNA__Policy_Issuing_State_picklist__c
                FROM VRNA__Policy__c
                WHERE Id IN :policyIds
                WITH SYSTEM_MODE
            ]
        );
    }

    @TestVisible
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Map<Id, Quote_Assist__c> getQuoteAssistsWithDetails(List<Id> quoteAssistIds) {
        return new Map<Id, Quote_Assist__c>(
            [
                SELECT
                    Id,
                    Quote_Assist_Type__c,
                    Policy__c,
                    Policy__r.VRNA__Policy_Type__c,
                    Policy__r.VRNA__Policy_Issuing_State_picklist__c,
                    Quote_Assist_Requested_By__c,
                    Quote_Assist_Requested_By__r.FirstName,
                    Quote_Assist_Requested_By__r.LastName,
                    Turnaround_Date__c,
                    OwnerId,
                    Owner.Name
                FROM Quote_Assist__c
                WHERE Id IN :quoteAssistIds
                WITH SYSTEM_MODE
            ]
        );
    }

    @TestVisible
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Set<String> getQueueMemberUserIds() {
        List<Group> queues = [
            SELECT Id
            FROM Group
            WHERE DeveloperName = :QUEUE_DEV_NAME AND Type = 'Queue'
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        if (queues.isEmpty()) {
            return new Set<String>();
        }

        Set<String> userIds = new Set<String>();
        for (GroupMember gm : [
            SELECT UserOrGroupId
            FROM GroupMember
            WHERE GroupId = :queues[0].Id
            WITH SYSTEM_MODE
        ]) {
            // Only include direct user members (not nested groups)
            if (gm.UserOrGroupId.getSObjectType() == User.SObjectType) {
                userIds.add(gm.UserOrGroupId);
            }
        }
        // Exclude inactive users at the source: inactive members would both break the
        // CustomNotification send and bounce the email send.
        return filterToActiveRecipients(userIds);
    }

    /**
     * @description Returns the subset of the supplied IDs that belong to active Users.
     *              CustomNotification.send() throws "recipientIds must be active to receive a
     *              notification" if any recipient is inactive, and email sends to inactive
     *              users fail, so callers must filter before dispatching.
     * @param recipientIds Candidate recipient IDs (expected to be User IDs)
     * @return Set of IDs that are active Users (empty set if input is null/empty)
     */
    @TestVisible
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static Set<String> filterToActiveRecipients(Set<String> recipientIds) {
        Set<String> activeIds = new Set<String>();
        if (recipientIds == null || recipientIds.isEmpty()) {
            return activeIds;
        }
        for (User u : [
            SELECT Id
            FROM User
            WHERE Id IN :recipientIds AND IsActive = TRUE
            WITH SYSTEM_MODE
        ]) {
            activeIds.add(u.Id);
        }
        return activeIds;
    }

    @TestVisible
    private static String renderTemplateHtml(Id templateId, Id whoId, Id whatId) {
        try {
            Messaging.SingleEmailMessage rendered = Messaging.renderStoredEmailTemplate(templateId, whoId, whatId);
            String html = rendered.getHTMLBody();
            if (String.isBlank(html)) {
                html = rendered.getPlainTextBody();
            }
            return html;
        } catch (Exception e) {
            Logger.error('Error rendering email template: ' + e.getMessage(), e);
            Logger.saveLog();
            return null;
        }
    }

    @TestVisible
    private static EmailTemplate getTemplate(String developerName) {
        if (String.isBlank(developerName)) {
            return null;
        }
        List<EmailTemplate> templates = [
            SELECT Id
            FROM EmailTemplate
            WHERE DeveloperName = :developerName
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        return templates.isEmpty() ? null : templates[0];
    }

    @TestVisible
    private static OrgWideEmailAddress getOrgWideEmail() {
        List<OrgWideEmailAddress> oweas = [
            SELECT Id
            FROM OrgWideEmailAddress
            WHERE Address = :ORG_WIDE_EMAIL AND IsVerified = TRUE
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        return oweas.isEmpty() ? null : oweas[0];
    }

    @TestVisible
    private static CustomNotificationType getNotificationType() {
        List<CustomNotificationType> types = [
            SELECT Id
            FROM CustomNotificationType
            WHERE DeveloperName = :NOTIFICATION_TYPE_DEVNAME
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        return types.isEmpty() ? null : types[0];
    }
}

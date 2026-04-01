/**
 * @description REST API to trigger quote-request submitted notifications and emails.
 * Fetches VF email template HTML, replaces {{placeholders}} with actual values, and sends.
 *
 * POST /services/apexrest/quote-request/v1/notify
 * Body: { "accountId": "001...", "policyTypes": ["Auto", "Home"] }
 */
@RestResource(urlMapping='/quote-request/v1/notify')
global with sharing class RI_QuoteRequestNotificationAPI {
    private static final String AGENT_TEMPLATE_DEVNAME = 'Quote_Request_Submitted_Agent';
    private static final String CUSTOMER_TEMPLATE_DEVNAME = 'Quote_Request_Submitted_Customer';
    private static final String NOTIFICATION_TYPE_DEVNAME = 'QuoteRequestSubmitted';
    private static final String ORG_WIDE_EMAIL = 'donotreply@renegadeinsurance.com';
    private static final String NOTIFICATION_TITLE = 'Quote Request Submitted';

    /** @description notify */
    @HttpPost
    global static void notify() {
        RestResponse res = RestContext.response;
        if (res == null) {
            res = new RestResponse();
            RestContext.response = res;
        }
        res.addHeader('Content-Type', 'application/json');
        try {
            String body = RestContext.request.requestBody.toString();
            RequestDto dto = (RequestDto) JSON.deserialize(body, RequestDto.class);
            if (dto.accountId == null) {
                respond(res, 400, new ResponseDto(false, 'accountId is required.'));
                return;
            }
            if (dto.policyTypes == null || dto.policyTypes.isEmpty()) {
                respond(res, 400, new ResponseDto(false, 'policyTypes is required and must not be empty.'));
                return;
            }
            String message = sendNotifications(dto.accountId, dto.policyTypes);
            respond(res, 200, new ResponseDto(true, message));
        } catch (Exception e) {
            respond(res, 500, new ResponseDto(false, e.getMessage()));
        }
    }

    /** @description RequestDto class */
    public class RequestDto {
        /** @description Account id */
        public Id accountId;
        /** @description Policy types */
        public List<String> policyTypes;
    }

    /** @description ResponseDto class */
    public class ResponseDto {
        /** @description Success */
        public Boolean success;
        /** @description Message */
        public String message;
        /** @description TODO */
        public ResponseDto(Boolean success, String msg) {
            this.success = success;
            this.message = msg;
        }
    }

    private static void respond(RestResponse res, Integer statusCode, ResponseDto dto) {
        res.statusCode = statusCode;
        res.responseBody = Blob.valueOf(JSON.serialize(dto));
    }

    @TestVisible
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static String sendNotifications(Id accountId, List<String> policyTypes) {
        Account acc = [
            SELECT
                Id,
                Name,
                VRNA__First_Name__c,
                OwnerId,
                VRNA__Account_Manager__c,
                VRNA__Account_Manager__r.FirstName,
                VRNA__Primary_Producer__c,
                VRNA__Primary_Producer__r.Name,
                VRNA__Primary_Producer__r.FirstName,
                VRNA__Primary_Producer__r.IsActive,
                VRNA__Primary_Producer__r.Email,
                VRNA__Account_Manager__r.Email,
                Insured_App_Link__c
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];

        OrgWideEmailAddress owea = getOrgWideEmail();
        CustomNotificationType notifType = getNotificationType();
        EmailTemplate agentTemplate = getTemplate(AGENT_TEMPLATE_DEVNAME);
        EmailTemplate customerTemplate = getTemplate(CUSTOMER_TEMPLATE_DEVNAME);

        if (owea == null) {
            return 'Missing org-wide email address.';
        }
        if (agentTemplate == null || customerTemplate == null) {
            return 'Missing email template(s).';
        }

        String policyTypesDisplay = String.join(policyTypes, ', ');
        String sfBaseUrl = URL.getOrgDomainURL().toExternalForm();
        String accountUrl = sfBaseUrl + '/' + acc.Id;
        Boolean producerIsActive = acc.VRNA__Primary_Producer__c != null && acc.VRNA__Primary_Producer__r.IsActive;
        Id recipientUserId = producerIsActive
            ? acc.VRNA__Primary_Producer__c
            : (acc.VRNA__Account_Manager__c != null ? acc.VRNA__Account_Manager__c : acc.OwnerId);
        String agentFirstName = producerIsActive
            ? safe(acc.VRNA__Primary_Producer__r.FirstName)
            : (acc.VRNA__Account_Manager__c != null ? safe(acc.VRNA__Account_Manager__r.FirstName) : '');
        String agentEmailAddress = producerIsActive
            ? safe(acc.VRNA__Primary_Producer__r.Email)
            : (acc.VRNA__Account_Manager__c != null ? safe(acc.VRNA__Account_Manager__r.Email) : '');
        String clientName = String.isNotBlank(acc.VRNA__First_Name__c) ? acc.VRNA__First_Name__c : acc.Name;
        String customerPortalLink = String.isNotBlank(acc.Insured_App_Link__c)
            ? acc.Insured_App_Link__c
            : getCustomerPortalLoginUrl();
        String submittedDate = Datetime.now().format('MMMM dd, yyyy');
        Id contactId = getContactIdForAccount(accountId);

        List<Messaging.SingleEmailMessage> allEmails = new List<Messaging.SingleEmailMessage>();

        String agentHtml = renderTemplateHtml(agentTemplate.Id, recipientUserId, acc.Id);
        if (String.isNotBlank(agentHtml)) {
            agentHtml = agentHtml.replace('{{AgentFirstName}}', safe(agentFirstName));
            agentHtml = agentHtml.replace('{{ClientName}}', safe(clientName));
            agentHtml = agentHtml.replace('{{PolicyTypes}}', safe(policyTypesDisplay));
            agentHtml = agentHtml.replace('{{AccountUrl}}', safe(accountUrl));
            agentHtml = agentHtml.replace('{{SubmittedDate}}', safe(submittedDate));

            Messaging.SingleEmailMessage agentEmail = new Messaging.SingleEmailMessage();
            agentEmail.setTargetObjectId(recipientUserId);
            agentEmail.setSubject('Quote Request Submitted - ' + acc.Name);
            agentEmail.setHtmlBody(agentHtml);
            agentEmail.setOrgWideEmailAddressId(owea.Id);
            agentEmail.setSaveAsActivity(false);
            allEmails.add(agentEmail);
        }

        if (notifType != null) {
            try {
                Messaging.CustomNotification notif = new Messaging.CustomNotification();
                notif.setTitle(NOTIFICATION_TITLE);
                notif.setBody('Quote request for ' + policyTypesDisplay + ' submitted by ' + clientName + '.');
                notif.setNotificationTypeId(notifType.Id);
                notif.setTargetId(acc.Id);
                notif.send(new Set<String>{ recipientUserId });
            } catch (Exception e) {
                // swallow – notification send can fail silently
            }
        }

        if (contactId != null) {
            Contact c = [SELECT Id, FirstName FROM Contact WHERE Id = :contactId LIMIT 1];
            String customerFirstName = String.isNotBlank(c.FirstName) ? c.FirstName : clientName;

            String customerHtml = renderTemplateHtml(customerTemplate.Id, contactId, acc.Id);
            if (String.isNotBlank(customerHtml)) {
                customerHtml = customerHtml.replace('{{CustomerFirstName}}', safe(customerFirstName));
                customerHtml = customerHtml.replace('{{PolicyTypes}}', safe(policyTypesDisplay));
                customerHtml = customerHtml.replace('{{SubmittedDate}}', safe(submittedDate));
                customerHtml = customerHtml.replace('{{CustomerPortalLink}}', safe(customerPortalLink));
                customerHtml = customerHtml.replace('{{AgentEmail}}', safe(agentEmailAddress));

                Messaging.SingleEmailMessage customerEmail = new Messaging.SingleEmailMessage();
                customerEmail.setTargetObjectId(contactId);
                customerEmail.setSubject('Quote Request Submitted');
                customerEmail.setHtmlBody(customerHtml);
                customerEmail.setOrgWideEmailAddressId(owea.Id);
                customerEmail.setSaveAsActivity(false);
                allEmails.add(customerEmail);
            }
        }

        if (!allEmails.isEmpty()) {
            Messaging.sendEmail(allEmails, false);
        }

        return 'Notifications sent for account ' + acc.Name + '.';
    }

    private static String safe(String val) {
        return val != null ? val : '';
    }

    /**
     * @description Returns the customer portal login URL from Custom Label Insured_App_Base_URL, or a default.
     */
    private static String getCustomerPortalLoginUrl() {
        String base = Label.Insured_App_Base_URL;
        if (String.isNotBlank(base)) {
            String normalized = base.replaceAll('/+$', '');
            return normalized + '/auth/login';
        }
        return 'https://customer.renegadeinsurance.com/auth/login';
    }

    private static Id getContactIdForAccount(Id accountId) {
        List<Contact> primary = [
            SELECT Id
            FROM Contact
            WHERE AccountId = :accountId AND IsPrimaryContact__c = TRUE AND Email != NULL
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        if (!primary.isEmpty()) {
            return primary.get(0).Id;
        }
        List<Contact> latest = [
            SELECT Id
            FROM Contact
            WHERE AccountId = :accountId AND Email != NULL
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        return latest.isEmpty() ? null : latest.get(0).Id;
    }

    private static String renderTemplateHtml(Id templateId, Id whoId, Id whatId) {
        Messaging.SingleEmailMessage rendered = Messaging.renderStoredEmailTemplate(templateId, whoId, whatId);
        return rendered.getHTMLBody();
    }

    private static EmailTemplate getTemplate(String developerName) {
        List<EmailTemplate> templates = [
            SELECT Id, Subject
            FROM EmailTemplate
            WHERE DeveloperName = :developerName
            LIMIT 1
        ];
        return templates.isEmpty() ? null : templates.get(0);
    }

    private static OrgWideEmailAddress getOrgWideEmail() {
        List<OrgWideEmailAddress> oweas = [
            SELECT Id
            FROM OrgWideEmailAddress
            WHERE Address = :ORG_WIDE_EMAIL AND IsVerified = TRUE
            LIMIT 1
        ];
        return oweas.isEmpty() ? null : oweas.get(0);
    }

    private static CustomNotificationType getNotificationType() {
        List<CustomNotificationType> types = [
            SELECT Id
            FROM CustomNotificationType
            WHERE DeveloperName = :NOTIFICATION_TYPE_DEVNAME
            LIMIT 1
        ];
        return types.isEmpty() ? null : types.get(0);
    }
}

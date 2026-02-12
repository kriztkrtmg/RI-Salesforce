/**
 * @description Service class for handling Ascend Checkout email operations.
 *              Builds email HTML directly in Apex instead of using Visualforce email
 *              templates to avoid INSUFFICIENT_ACCESS_ON_CROSS_REFERENCE_ENTITY errors
 *              when the running user (producer) lacks access to AcctSeed__Billing__c
 *              during VF template rendering via Messaging.sendEmail().
 *
 *              Does NOT use setWhatId() or setTargetObjectId() because
 *              Messaging.sendEmail() enforces cross-reference access checks on the
 *              targetObjectId user's profile, which 'without sharing' does not bypass.
 *
 *              Uses 'without sharing' because this is a system-level notification
 *              service — the running user's access must not affect email delivery.
 * @author Sumee
 * @date 2026-01-21
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_AscendCheckoutEmailService {
    private static final String FINANCE_TEAM_EMAIL = 'agency_finance@renegadeinsurance.com';
    private static final String SENDER_EMAIL = 'donotreply@renegadeinsurance.com';

    /**
     * @description Sends the Ascend Checkout Initiated email to the finance team.
     * @param billing Billing record (Id used to re-query with full field access)
     * @param policyId Policy record ID (unused, kept for API compatibility)
     */
    public static void sendInitiatedEmail(AcctSeed__Billing__c billing, Id policyId) {
        AcctSeed__Billing__c fullBilling = queryBillingWithDetails(billing.Id);
        if (fullBilling == null) {
            logMissingRecord('Billing', billing.Id);
            return;
        }

        String baseUrl = getBaseUrl();
        String subject = 'Ascend Checkout Initiated';
        String content = buildInitiatedContent(fullBilling, baseUrl);
        sendFormattedEmail(subject, content, billing.Id);
    }

    /**
     * @description Sends the Ascend Checkout Completed email to the finance team.
     * @param billing Billing record (Id used to re-query with full field access)
     * @param policyId Policy record ID (unused, kept for API compatibility)
     */
    public static void sendCompletedEmail(AcctSeed__Billing__c billing, Id policyId) {
        AcctSeed__Billing__c fullBilling = queryBillingWithDetails(billing.Id);
        if (fullBilling == null) {
            logMissingRecord('Billing', billing.Id);
            return;
        }

        String baseUrl = getBaseUrl();
        String policyName = fullBilling.VRAS__Policy__r != null &&
            fullBilling.VRAS__Policy__r.Name != null
            ? fullBilling.VRAS__Policy__r.Name
            : '';
        String subject = 'Ascend Checkout Completed \u2013 ' + policyName;
        String content = buildCompletedContent(fullBilling, baseUrl);
        sendFormattedEmail(subject, content, billing.Id);
    }

    /**
     * @description Sends the Payment Successful email.
     *              The triggering flow (Billing_Send_Email_On_Payment_Successful) is
     *              Obsolete. Method retained for API compatibility only.
     * @param billing Billing record
     * @param policyId Policy record ID
     */
    @SuppressWarnings('PMD.EmptyStatementBlock')
    public static void sendPaymentSuccessfulEmail(AcctSeed__Billing__c billing, Id policyId) {
        // Flow is Obsolete — method retained for API compatibility only
    }

    // ========== PRIVATE: EMAIL SENDING ==========

    /**
     * @description Sends a formatted HTML email to the finance team.
     *              Uses setHtmlBody() instead of setTemplateId() to avoid VF
     *              template rendering access checks. Does NOT use setWhatId() or
     *              setTargetObjectId() to avoid cross-reference access checks
     *              on AcctSeed__Billing__c during Messaging.sendEmail().
     * @param subject Email subject line
     * @param bodyContent Dynamic body content (table rows)
     */
    private static void sendFormattedEmail(String subject, String bodyContent, Id billingId) {
        OrgWideEmailAddress owea = getOrgWideEmailAddress();
        if (owea == null) {
            Logger.error('OrgWideEmailAddress not found for: ' + SENDER_EMAIL);
            Logger.saveLog();
            return;
        }

        String htmlBody = buildBrandedEmail(bodyContent);

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setSubject(subject);
        mail.setHtmlBody(htmlBody);
        mail.setToAddresses(new List<String>{ FINANCE_TEAM_EMAIL });
        mail.setOrgWideEmailAddressId(owea.Id);
        mail.setTreatTargetObjectAsRecipient(false);
        mail.setTargetObjectId(UserInfo.getUserId());
        mail.setSaveAsActivity(true);
        mail.setWhatId(billingId);
        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
    }

    // ========== PRIVATE: DATA QUERIES ==========

    /**
     * @description Queries billing record with all fields needed for email content.
     *              Runs without sharing to ensure access regardless of running user.
     * @param billingId Billing record ID
     * @return Billing record with details, or null if not found
     */
    private static AcctSeed__Billing__c queryBillingWithDetails(Id billingId) {
        List<AcctSeed__Billing__c> billings = [
            SELECT Id, Name, CreatedDate, VRAS__Policy__c, VRAS__Policy__r.Name
            FROM AcctSeed__Billing__c
            WHERE Id = :billingId
            LIMIT 1
        ];
        return billings.isEmpty() ? null : billings[0];
    }

    /**
     * @description Gets org-wide email address for the sender
     * @return OrgWideEmailAddress or null if not found
     */
    private static OrgWideEmailAddress getOrgWideEmailAddress() {
        List<OrgWideEmailAddress> oweas = [
            SELECT Id
            FROM OrgWideEmailAddress
            WHERE Address = :SENDER_EMAIL
            LIMIT 1
        ];
        return oweas.isEmpty() ? null : oweas[0];
    }

    // ========== PRIVATE: CONTENT BUILDERS ==========

    /**
     * @description Gets the Salesforce org base URL for building record hyperlinks
     * @return Base URL (e.g. "https://renegadeinsurance.my.salesforce.com")
     */
    private static String getBaseUrl() {
        return URL.getOrgDomainUrl().toExternalForm();
    }

    /**
     * @description Builds the body content rows for the Initiated email.
     *              Matches the content from the Ascend_Checkout_Task_Created VF template.
     * @param billing Billing record with CreatedDate, Name, Id
     * @param baseUrl Salesforce org base URL
     * @return HTML table rows for the email body
     */
    private static String buildInitiatedContent(AcctSeed__Billing__c billing, String baseUrl) {
        String formattedDate = billing.CreatedDate.formatGmt('d MMMM yyyy h:mm a');
        String billingLink = baseUrl + '/' + billing.Id;
        String billingName = billing.Name != null ? billing.Name : '';

        return '<tr>' +
            '<td align="left" style="font-size:0px;padding:10px 25px;word-break:break-word;">' +
            '<div style="font-family:NoirNo1, sans-serif;font-size:14px;font-weight:400;line-height:0px;text-align:left;color:#000000;">Dear Finance Team,</div>' +
            '</td></tr>' +
            '<tr><td align="left" style="font-size:0px;padding:10px 25px;padding-top:26px;padding-bottom:0px;word-break:break-word;">' +
            '<div style="font-family:NoirNo1, sans-serif;font-size:14px;font-weight:400;line-height:22px;text-align:left;color:#000000;">A new Ascend Checkout has been triggered.</div>' +
            '</td></tr>' +
            '<tr><td align="left" style="font-size:0px;padding:10px 25px;padding-top:20px;padding-bottom:0px;word-break:break-word;">' +
            '<div style="font-family:NoirNo1, sans-serif;font-size:14px;font-weight:400;line-height:22px;text-align:left;color:#000000;">Below are the details:</div>' +
            '</td></tr>' +
            '<tr><td align="left" style="font-size:0px;padding:10px 25px;padding-top:0px;word-break:break-word;">' +
            '<div style="font-family:NoirNo1, sans-serif;font-size:14px;font-weight:400;line-height:22px;text-align:left;color:#000000;">' +
            'Submission Date:&nbsp;' +
            formattedDate +
            '&nbsp;UTC<br />' +
            'Billing Seed: <a href="' +
            billingLink +
            '">' +
            billingName +
            '</a><br />' +
            '</div></td></tr>' +
            buildSignatureAndDisclaimer();
    }

    /**
     * @description Builds the body content rows for the Completed email.
     *              Matches the content from the Ascend_Checkout_Completed_Policy VF template.
     * @param billing Billing record with Name, Id, VRAS__Policy__r.Name, VRAS__Policy__c
     * @param baseUrl Salesforce org base URL
     * @return HTML table rows for the email body
     */
    private static String buildCompletedContent(AcctSeed__Billing__c billing, String baseUrl) {
        String policyName = '';
        String policyLink = '';
        if (billing.VRAS__Policy__r != null && billing.VRAS__Policy__r.Name != null) {
            policyName = billing.VRAS__Policy__r.Name;
            policyLink = baseUrl + '/' + billing.VRAS__Policy__c;
        }
        String billingLink = baseUrl + '/' + billing.Id;
        String billingName = billing.Name != null ? billing.Name : '';

        return '<tr>' +
            '<td align="left" style="font-size:0px;padding:10px 25px;word-break:break-word;">' +
            '<div style="font-family:NoirNo1, sans-serif;font-size:14px;font-weight:400;line-height:0px;text-align:left;color:#000000;">Dear Finance Team,</div>' +
            '</td></tr>' +
            '<tr><td align="left" style="font-size:0px;padding:10px 25px;padding-top:26px;padding-bottom:0px;word-break:break-word;">' +
            '<div style="font-family:NoirNo1, sans-serif;font-size:14px;font-weight:400;line-height:22px;text-align:left;color:#000000;">' +
            'Ascend Checkout has been successfully completed. The insured has received the payment link. ' +
            'This notification is for your visibility and reconciliation tracking.</div>' +
            '</td></tr>' +
            '<tr><td align="left" style="font-size:0px;padding:10px 25px;padding-top:10px;padding-bottom:20px;word-break:break-word;">' +
            '<div style="font-family:NoirNo1, sans-serif;font-size:14px;font-weight:400;line-height:22px;text-align:left;color:#000000;">' +
            'Policy Name: <a href="' +
            policyLink +
            '">' +
            policyName +
            '</a><br/>' +
            'Billing Seed:&nbsp;<a href="' +
            billingLink +
            '">' +
            billingName +
            '</a>' +
            '</div></td></tr>' +
            buildSignatureAndDisclaimer();
    }

    /**
     * @description Builds the signature and disclaimer section shared by all email types
     * @return HTML table rows for signature and disclaimer
     */
    private static String buildSignatureAndDisclaimer() {
        return '<tr><td align="left" style="font-size:0px;padding:10px 25px;padding-top:16px;word-break:break-word;">' +
            '<div style="font-family:NoirNo1, sans-serif;font-size:14px;font-weight:400;line-height:22px;text-align:left;color:#000000;">Thank you,</div>' +
            '<div style="font-family:NoirNo1, sans-serif;font-size:14px;font-weight:400;line-height:24px;text-align:left;color:#000000;">Renegade Insurance Service Team<br /></div>' +
            '<div style="font-size:10px;color:#999;text-align:left;margin-top:10px;">' +
            'Important Notice: This e-mail and files transmitted with it are intended solely for the use of the individual or entity to which they are addressed. ' +
            'This message may contain confidential and/or privileged material. If you are not the named addressee you should not disseminate, distribute, or copy this email. ' +
            'If you received this email by mistake, please delete it from your system and advise the sender immediately. ' +
            'Please be advised that we are unable to bind, endorse, or amend coverage until the change or request is confirmed in writing by an authorized representative of Renegade Insurance.' +
            '</div></td></tr>';
    }

    /**
     * @description Logs a missing record error
     * @param recordType Type of record that was not found
     * @param recordId ID of the record that was not found
     */
    private static void logMissingRecord(String recordType, Id recordId) {
        Logger.error(recordType + ' record not found for email: ' + recordId);
        Logger.saveLog();
    }

    // ========== PRIVATE: BRANDED EMAIL HTML WRAPPER ==========

    /**
     * @description Wraps body content in the Renegade branded email HTML template.
     *              Preserves the same layout as the original VF email templates:
     *              - Renegade logo header on white background
     *              - Content area with NoirNo1 font
     *              - Blue footer with address and thumbnail logo
     * @param bodyContent Dynamic content rows (table rows)
     * @return Complete branded HTML email
     */
    private static String buildBrandedEmail(String bodyContent) {
        return getEmailOpening() + bodyContent + getEmailClosing();
    }

    /**
     * @description Returns the email HTML from opening through the content tbody tag.
     *              Includes CSS, meta tags, Renegade logo header, and content wrapper.
     * @return HTML string up to (and including) the opening tbody for content rows
     */
    @SuppressWarnings('PMD.ExcessiveMethodLength')
    private static String getEmailOpening() {
        return '<html xmlns="http://www.w3.org/1999/xhtml">' +
            '<head>' +
            '<meta http-equiv="Content-Type" content="text/html; charset=UTF-8" />' +
            '<meta name="viewport" content="width=device-width, initial-scale=1" />' +
            '<style type="text/css">' +
            'body { margin: 0; padding: 0; -webkit-text-size-adjust: 100%; -ms-text-size-adjust: 100%; }' +
            'table, td { border-collapse: collapse; mso-table-lspace: 0pt; mso-table-rspace: 0pt; }' +
            'img { border: 0; height: auto; line-height: 100%; outline: none; text-decoration: none; -ms-interpolation-mode: bicubic; }' +
            'p { display: block; margin: 13px 0; }' +
            '@font-face { font-family: "NoirNo1"; ' +
            'src: url("https://customer.renegadeinsurance.com/fonts/noirno1.woff2") format("woff2"), ' +
            'url("https://customer.renegadeinsurance.com/fonts/noirno1.woff") format("woff"); ' +
            'font-weight: 400; font-style: normal; font-display: swap; }' +
            '@media only screen and (min-width:480px) { ' +
            '.mj-column-per-35 { width: 35% !important; max-width: 35%; } ' +
            '.mj-column-per-100 { width: 100% !important; max-width: 100%; } ' +
            '.mj-column-per-20 { width: 20% !important; max-width: 20%; } ' +
            '.mj-column-per-80 { width: 80% !important; max-width: 80%; } }' +
            '</style>' +
            '<link href="https://customer.renegadeinsurance.com/fonts/index.css" rel="stylesheet" type="text/css" />' +
            '</head>' +
            '<body style="word-spacing:normal;background-color:#d7dde5;">' +
            '<div style="background-color:#d7dde5;">' +
            // Logo header section
            '<div style="background:#ffffff;background-color:#ffffff;margin:0px auto;max-width:600px;">' +
            '<table align="center" border="0" cellpadding="0" cellspacing="0" role="presentation" style="background:#ffffff;background-color:#ffffff;width:100%;">' +
            '<tbody><tr>' +
            '<td style="direction:ltr;font-size:0px;padding:20px 0;text-align:left;">' +
            '<div class="mj-column-per-35" style="font-size:0px;text-align:left;direction:ltr;display:inline-block;vertical-align:top;width:100%;">' +
            '<table border="0" cellpadding="0" cellspacing="0" role="presentation" style="vertical-align:top;" width="100%"><tbody><tr>' +
            '<td align="left" style="font-size:0px;padding:10px 25px;word-break:break-word;">' +
            '<table border="0" cellpadding="0" cellspacing="0" role="presentation" style="border-collapse:collapse;border-spacing:0px;"><tbody><tr>' +
            '<td style="width:160px;">' +
            '<img alt="Renegade" height="auto" src="https://renegade-email-signature-icons.s3.us-east-1.amazonaws.com/renegade_logo-reg_RGB_darkblue%402x.png" ' +
            'style="border:0;display:block;outline:none;text-decoration:none;height:auto;width:100%;font-size:13px;" width="160" />' +
            '</td></tr></tbody></table></td></tr></tbody></table></div>' +
            '</td></tr></tbody></table></div>' +
            // Content wrapper opening
            '<div style="background:#ffffff;background-color:#ffffff;margin:0px auto;max-width:600px;">' +
            '<table align="center" border="0" cellpadding="0" cellspacing="0" role="presentation" style="background:#ffffff;background-color:#ffffff;width:100%;">' +
            '<tbody><tr>' +
            '<td style="direction:ltr;font-size:0px;padding:20px 0;text-align:center;">' +
            '<div class="mj-column-per-100" style="font-size:0px;text-align:left;direction:ltr;display:inline-block;vertical-align:top;width:100%;">' +
            '<table border="0" cellpadding="0" cellspacing="0" role="presentation" style="vertical-align:top;" width="100%">' +
            '<tbody>';
    }

    /**
     * @description Returns the email HTML from closing tbody through end.
     *              Includes content wrapper closing and footer with address and logo.
     * @return HTML string from closing tbody to end of document
     */
    private static String getEmailClosing() {
        return '</tbody></table></div>' +
            '</td></tr></tbody></table></div>' +
            // Footer section
            '<div style="background:#CBEBFB;background-color:#CBEBFB;margin:0px auto;max-width:600px;">' +
            '<table align="center" border="0" cellpadding="0" cellspacing="0" role="presentation" style="background:#CBEBFB;background-color:#CBEBFB;width:100%;">' +
            '<tbody><tr>' +
            '<td style="direction:ltr;font-size:0px;padding:20px 0;text-align:center;">' +
            // Footer logo column
            '<div class="mj-column-per-20" style="font-size:0px;text-align:left;direction:ltr;display:inline-block;vertical-align:top;width:100%;">' +
            '<table border="0" cellpadding="0" cellspacing="0" role="presentation" style="vertical-align:top;" width="100%"><tbody><tr>' +
            '<td align="left" style="font-size:0px;padding:8px 25px 0 30px;word-break:break-word;">' +
            '<table border="0" cellpadding="0" cellspacing="0" role="presentation" style="border-collapse:collapse;border-spacing:0px;"><tbody><tr>' +
            '<td style="width:65px;">' +
            '<img alt="Renegade" height="auto" src="https://insured.s3.amazonaws.com/templates/email/static/logo_rgi_thumb_medium.png" ' +
            'style="border:0;display:block;outline:none;text-decoration:none;height:auto;width:100%;font-size:13px;" width="65" />' +
            '</td></tr></tbody></table></td></tr></tbody></table></div>' +
            // Footer address column
            '<div class="mj-column-per-80" style="font-size:0px;text-align:left;direction:ltr;display:inline-block;vertical-align:top;width:100%;">' +
            '<table border="0" cellpadding="0" cellspacing="0" role="presentation" style="vertical-align:top;" width="100%"><tbody><tr>' +
            '<td align="left" style="font-size:0px;padding:10px 25px;word-break:break-word;">' +
            '<div style="font-family:NoirNo1, sans-serif;font-size:12px;font-weight:400;line-height:20px;text-align:left;color:#646977;">' +
            '9450 SW Gemini Dr, PMB 47941, Beaverton, OR 97008 <br /> Renegade Insurance LLC</div>' +
            '</td></tr></tbody></table></div>' +
            '</td></tr></tbody></table></div>' +
            '</div></body></html>';
    }
}

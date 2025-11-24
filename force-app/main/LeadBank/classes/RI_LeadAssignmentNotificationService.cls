/**
 * @description Service for sending emails related to lead assignments.
 * Contains email logic for when leads are assigned to users.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_LeadAssignmentNotificationService {
    /**
     * @description Creates a Lead record from Policy when a lead is assigned.
     * Notification and email are handled by flow.
     * Uses without sharing to ensure Lead can be created regardless of record access.
     * @param policyId The Policy ID (lead) that was assigned.
     * @param assignedToUserId The User ID the lead is assigned to.
     * @return Id The created Lead ID, or null if creation failed.
     */
    public static Id sendNotificationToAssignedUser(Id policyId, Id assignedToUserId) {
        try {
            // Validate assignedToUserId
            if (assignedToUserId == null) {
                Logger.debug('ERROR: AssignedToUserId is null - cannot create Lead for Policy: ' + policyId);
                return null;
            }

            // Validate policyId
            if (policyId == null) {
                Logger.debug('ERROR: PolicyId is null - cannot create Lead for user: ' + assignedToUserId);
                return null;
            }

            // Get Policy record with all necessary fields for Lead creation
            List<VRNA__Policy__c> policies = [
                SELECT Id, Name,
                       VRNA__Account__c,
                       VRNA__Account__r.Name,
                       VRNA__Policy_Issuing_State_picklist__c,
                       VRNA__Policy_Type__c,
                       VRNA__Account__r.VRNA__Referral_Source__c,
                       VRNA__Effective_Date__c,
                       VRNA__Current_Annual_Premium__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];

            if (policies.isEmpty()) {
                Logger.debug('ERROR: Policy record not found: ' + policyId);
                return null;
            }

            VRNA__Policy__c policy = policies[0];

            // Create Lead record from Policy
            Lead newLead = createLeadFromPolicy(policy, assignedToUserId);
            
            if (newLead == null || newLead.Id == null) {
                Logger.debug('ERROR: Failed to create Lead record for Policy: ' + policyId);
                return null;
            }

            Logger.debug('Lead created successfully: ' + newLead.Id + ' for Policy: ' + policyId + ', assigned to user: ' + assignedToUserId);
            // Notification and email are handled by flow
            return newLead.Id;

        } catch (Exception e) {
            Logger.debug('ERROR creating Lead from Policy: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Creates a Lead record from Policy data when a lead is assigned.
     * @param policy The Policy record to create Lead from.
     * @param assignedToUserId The User ID the lead is assigned to.
     * @return Lead The created Lead record, or null if creation failed.
     */
    private static Lead createLeadFromPolicy(VRNA__Policy__c policy, Id assignedToUserId) {
        try {
            // CRUD check
            if (!Schema.sObjectType.Lead.isAccessible() || !Schema.sObjectType.Lead.isCreateable()) {
                Logger.debug('ERROR: You do not have permission to create Lead records.');
                return null;
            }

            // Get Account name for Lead Company/Name
            String accountName = policy.VRNA__Account__r != null && String.isNotBlank(policy.VRNA__Account__r.Name)
                ? policy.VRNA__Account__r.Name
                : 'Unknown';

            // Create Lead record
            Lead newLead = new Lead();
            newLead.Company = accountName;
            newLead.LastName = accountName; // Required field
            newLead.Status = 'Open - Not Contacted'; // Default status
            newLead.Policy__c = policy.Id; // Link to Policy
            newLead.Policy_Type__c = policy.VRNA__Policy_Type__c;
            newLead.Risk_State__c = policy.VRNA__Policy_Issuing_State_picklist__c;
            newLead.Target_Premium__c = policy.VRNA__Current_Annual_Premium__c;
            newLead.Lead_Assigned_To__c = assignedToUserId;

            // Check field-level security
            if (!Schema.sObjectType.Lead.fields.Company.isCreateable() ||
                !Schema.sObjectType.Lead.fields.LastName.isCreateable() ||
                !Schema.sObjectType.Lead.fields.Status.isCreateable() ||
                !Schema.sObjectType.Lead.fields.Policy__c.isCreateable() ||
                !Schema.sObjectType.Lead.fields.OwnerId.isCreateable()) {
                Logger.debug('ERROR: You do not have permission to create required Lead fields.');
                return null;
            }

            insert newLead;
            Logger.debug('Lead created successfully: ' + newLead.Id + ' for Policy: ' + policy.Id);
            return newLead;

        } catch (Exception e) {
            Logger.debug('ERROR creating Lead from Policy: ' + e.getMessage() + ' Stack: ' + e.getStackTraceString());
            System.debug(LoggingLevel.ERROR, 'ERROR creating Lead from Policy: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Sends an email to the assigned user when a lead is assigned to them.
     * @param policy The Policy record that was assigned.
     * @param assignedUser The User who was assigned the lead.
     * @param lead The Lead record that was created.
     * 
     * @deprecated Email sending is now handled by the Unique_Lead_Per_Policy flow.
     */
    /* COMMENTED OUT - Email is now sent via Flow
    private static void sendAssignmentEmail(VRNA__Policy__c policy, User assignedUser, Lead lead) {
        try {
            // Validate user has email
            if (String.isBlank(assignedUser.Email)) {
                String errorMsg = 'ERROR: User has no email address: ' + assignedUser.Id;
                Logger.debug(errorMsg);
                System.debug(LoggingLevel.ERROR, errorMsg);
                return;
            }

            System.debug(LoggingLevel.INFO, 'Attempting to send email to: ' + assignedUser.Email);

            // Get org-wide email address - check if it's verified
            List<OrgWideEmailAddress> owea = [
                SELECT Id, Address, IsVerified
                FROM OrgWideEmailAddress 
                WHERE Address = 'donotreply@renegadeinsurance.com' 
                LIMIT 1
            ];

            if (owea.isEmpty()) {
                String errorMsg = 'ERROR: Org-wide email address not found: donotreply@renegadeinsurance.com';
                Logger.debug(errorMsg);
                System.debug(LoggingLevel.ERROR, errorMsg);
                return;
            }

            if (!owea[0].IsVerified) {
                String errorMsg = 'ERROR: Org-wide email address is not verified: ' + owea[0].Address;
                Logger.debug(errorMsg);
                System.debug(LoggingLevel.ERROR, errorMsg);
                return;
            }

            System.debug(LoggingLevel.INFO, 'Using org-wide email address: ' + owea[0].Address + ' (ID: ' + owea[0].Id + ')');

            // Build email content
            String emailSubject = 'You\'ve Got a New Lead!';
            String emailBody = buildEmailBody(policy, assignedUser, lead);

            // Create email message
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            
            mail.setOrgWideEmailAddressId(owea[0].Id);

            // Use setToAddresses for Users instead of setTargetObjectId for better reliability
            mail.setToAddresses(new List<String>{ assignedUser.Email });
            // Set WhatId to Lead instead of Policy
            mail.setWhatId(lead != null && lead.Id != null ? lead.Id : policy.Id);
            mail.setSubject(emailSubject);
            mail.setHtmlBody(emailBody);
            // saveAsActivity must be false when sending emails to Users
            mail.setSaveAsActivity(false);

            System.debug(LoggingLevel.INFO, 'Email message configured - To: ' + assignedUser.Email + ', Subject: ' + emailSubject);

            // Send email and check results
            List<Messaging.SendEmailResult> results = Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
            
            if (results != null && !results.isEmpty()) {
                Messaging.SendEmailResult result = results[0];
                if (result.isSuccess()) {
                    String successMsg = 'Lead assignment email sent successfully to user: ' + assignedUser.Id + ' (' + assignedUser.Email + ') for policy: ' + policy.Id;
                    Logger.debug(successMsg);
                    System.debug(LoggingLevel.INFO, successMsg);
                } else {
                    String errorMsg = 'Failed to send email. Errors: ';
                    for (Messaging.SendEmailError error : result.getErrors()) {
                        errorMsg += error.getMessage() + ' (' + error.getStatusCode() + '); ';
                    }
                    Logger.debug('ERROR sending lead assignment email: ' + errorMsg);
                    System.debug(LoggingLevel.ERROR, 'ERROR sending lead assignment email: ' + errorMsg);
                }
            } else {
                String errorMsg = 'ERROR: No results returned from sendEmail';
                Logger.debug(errorMsg);
                System.debug(LoggingLevel.ERROR, errorMsg);
            }

        } catch (Exception e) {
            String errorMsg = 'ERROR sending lead assignment email: ' + e.getMessage() + ' Stack: ' + e.getStackTraceString();
            Logger.debug(errorMsg);
            System.debug(LoggingLevel.ERROR, errorMsg);
            // Don't throw - email failure shouldn't break the assignment process
        }
    }
    */

    /**
     * @description Escapes HTML special characters to prevent XSS attacks.
     * @param input The string to escape.
     * @return String The escaped string.
     * 
     * @deprecated Only used by sendAssignmentEmail which is now handled by Flow.
     */
    /* COMMENTED OUT - Only used by email sending which is now handled by Flow
    private static String escapeHtml(String input) {
        if (String.isBlank(input)) {
            return input;
        }
        return input.replace('&', '&amp;')
                   .replace('<', '&lt;')
                   .replace('>', '&gt;')
                   .replace('"', '&quot;')
                   .replace('\'', '&#39;');
    }
    */

    /**
     * @description Builds the HTML email body for lead assignment notification.
     * @param policy The Policy record that was assigned.
     * @param assignedUser The User who was assigned the lead.
     * @param lead The Lead record that was created.
     * @return String The HTML email body.
     * 
     * @deprecated Email sending is now handled by the Unique_Lead_Per_Policy flow.
     */
    /* COMMENTED OUT - Email is now sent via Flow
    private static String buildEmailBody(VRNA__Policy__c policy, User assignedUser, Lead lead) {
        String agentName = String.isNotBlank(assignedUser.FirstName) ? assignedUser.FirstName : assignedUser.Name;
        String riskState = String.isNotBlank(policy.VRNA__Policy_Issuing_State_picklist__c) 
            ? policy.VRNA__Policy_Issuing_State_picklist__c 
            : 'N/A';
        String product = String.isNotBlank(policy.VRNA__Policy_Type__c) 
            ? policy.VRNA__Policy_Type__c 
            : 'N/A';
        String source = (policy.VRNA__Account__r != null && 
                        String.isNotBlank(policy.VRNA__Account__r.VRNA__Referral_Source__c))
            ? policy.VRNA__Account__r.VRNA__Referral_Source__c 
            : 'N/A';
        
        // Format effective date if available
        String effectiveDateHtml = '';
        if (policy.VRNA__Effective_Date__c != null) {
            Date effDate = policy.VRNA__Effective_Date__c;
            effectiveDateHtml = '<p><b>Effective Date:</b> ' + effDate.format() + '</p>';
        }

        // Get org URL for the link - route to Lead instead of Policy
        String orgUrl = URL.getOrgDomainUrl().toExternalForm();
        String leadUrl = orgUrl + '/lightning/r/Lead/' + lead.Id + '/view';

        // Build HTML email body
        String htmlBody = '<html xmlns="http://www.w3.org/1999/xhtml">' +
            '<head>' +
            '<meta http-equiv="Content-Type" content="text/html; charset=UTF-8" />' +
            '<style type="text/css">' +
            'body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; }' +
            'p { margin: 10px 0; }' +
            'a { color: #0066cc; text-decoration: underline; }' +
            '</style>' +
            '</head>' +
            '<body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333; padding: 20px;">' +
            '<div style="max-width: 600px; margin: 0 auto;">' +
            '<h2 style="color: #000;">You\'ve Got a New Lead!</h2>' +
            '<p>Hello <b>' + escapeHtml(agentName) + '</b>,</p>' +
            '<p>A new lead has been assigned to you—here\'s everything you need to get started:</p>' +
            '<div style="margin: 20px 0;">' +
            '<p><b>Risk State:</b> ' + escapeHtml(riskState) + '</p>' +
            '<p><b>Product:</b> ' + escapeHtml(product) + '</p>' +
            '<p><b>Source:</b> ' + escapeHtml(source) + '</p>' +
            effectiveDateHtml +
            '</div>' +
            '<p>Claim the lead to unlock the full details and begin your outreach. This is a great opportunity to connect with a new prospect — write the business, deliver a strong experience, and continue growing your book!</p>' +
            '<p><a href="' + leadUrl + '">Click here</a> to see more details about this lead.</p>' +
            '<p>Thanks!</p>' +
            '</div>' +
            '</body>' +
            '</html>';

        return htmlBody;
    }
    */

    /**
     * @description Test method to verify email configuration and send a test email.
     * This can be called from Anonymous Apex or Developer Console to debug email issues.
     * @param testUserId The User ID to send a test email to.
     * @param testPolicyId Optional Policy ID to use for the test email. If null, a dummy policy will be used.
     * @return String Status message indicating success or failure.
     * 
     * @example
     * // Run in Anonymous Apex:
     * String result = RI_LeadAssignmentNotificationService.testEmailConfiguration(UserInfo.getUserId(), null);
     * System.debug(result);
     */
    public static String testEmailConfiguration(Id testUserId, Id testPolicyId) {
        String result = '';
        try {
            // Check user email
            List<User> testUsers = [
                SELECT Id, Name, FirstName, Email, IsActive
                FROM User
                WHERE Id = :testUserId
                LIMIT 1
            ];
            
            if (testUsers.isEmpty()) {
                return 'ERROR: User not found with ID: ' + testUserId;
            }
            
            User testUser = testUsers[0];
            result += 'User found: ' + testUser.Name + ' (' + testUser.Id + ')\n';
            result += 'User Email: ' + (String.isBlank(testUser.Email) ? 'MISSING!' : testUser.Email) + '\n';
            result += 'User Active: ' + testUser.IsActive + '\n';
            
            if (String.isBlank(testUser.Email)) {
                return result + '\nERROR: User has no email address configured!';
            }
            
            // Check org-wide email address
            List<OrgWideEmailAddress> owea = [
                SELECT Id, Address, IsVerified, DisplayName
                FROM OrgWideEmailAddress 
                WHERE Address = 'donotreply@renegadeinsurance.com' 
                LIMIT 1
            ];
            
            if (owea.isEmpty()) {
                return result + '\nERROR: Org-wide email address not found: donotreply@renegadeinsurance.com\n' +
                       'Please create this org-wide email address in Setup > Email Administration > Org-Wide Addresses';
            }
            
            result += '\nOrg-Wide Email Address: ' + owea[0].Address + '\n';
            result += 'Display Name: ' + owea[0].DisplayName + '\n';
            result += 'Is Verified: ' + owea[0].IsVerified + '\n';
            
            if (!owea[0].IsVerified) {
                return result + '\nERROR: Org-wide email address is NOT verified!\n' +
                       'Please verify the email address in Setup > Email Administration > Org-Wide Addresses';
            }
            
            // Create or use test policy
            VRNA__Policy__c testPolicy;
            if (testPolicyId != null) {
                List<VRNA__Policy__c> policies = [
                    SELECT Id, 
                           VRNA__Account__c,
                           VRNA__Policy_Issuing_State_picklist__c,
                           VRNA__Policy_Type__c,
                           VRNA__Account__r.VRNA__Referral_Source__c,
                           VRNA__Effective_Date__c
                    FROM VRNA__Policy__c
                    WHERE Id = :testPolicyId
                    LIMIT 1
                ];
                if (!policies.isEmpty()) {
                    testPolicy = policies[0];
                }
            }
            
            if (testPolicy == null) {
                // Create a dummy policy object for testing
                testPolicy = new VRNA__Policy__c(
                    Id = testPolicyId != null ? testPolicyId : UserInfo.getUserId(), // Use user ID as dummy
                    VRNA__Policy_Issuing_State_picklist__c = 'Test State',
                    VRNA__Policy_Type__c = 'Test Product',
                    VRNA__Effective_Date__c = Date.today()
                );
                result += '\nUsing test policy data (not a real policy record)\n';
            } else {
                result += '\nUsing real policy: ' + testPolicy.Id + '\n';
            }
            
            // Create a dummy Lead for testing
            Lead testLead = new Lead(
                Id = testPolicyId != null ? testPolicyId : UserInfo.getUserId(), // Use policy/user ID as dummy
                Company = 'Test Company',
                LastName = 'Test Lead',
                Status = 'Open - Not Contacted',
                Policy__c = testPolicyId
            );
            
            // Attempt to send email
            result += '\nEmail sending is now handled by Flow (Unique_Lead_Per_Policy).\n';
            result += 'To test email, create a Lead_Bank__c record via the assignment process.\n';
            // sendAssignmentEmail(testPolicy, testUser, testLead); // COMMENTED OUT - Email is now sent via Flow
            
            result += '\nTest email configuration check completed.\n';
            result += 'If email was not received, check:\n';
            result += '1. Spam/Junk folder\n';
            result += '2. Email Deliverability settings (Setup > Email Administration > Deliverability)\n';
            result += '3. Debug logs for any error messages\n';
            
            return result;
            
        } catch (Exception e) {
            return result + '\nERROR in testEmailConfiguration: ' + e.getMessage() + '\nStack: ' + e.getStackTraceString();
        }
    }

}
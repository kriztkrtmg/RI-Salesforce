/**
 * @description Controller for Email Template Builder LWC
 *              Handles merge fields retrieval and email template creation
 * @author Renegade
 */
public with sharing class RI_EmailTemplateBuilderController {
    /**
     * @description Wrapper class for email template data
     */
    public class EmailTemplateData {
        @AuraEnabled
        public String templateName;
        @AuraEnabled
        public String templateDescription;
        @AuraEnabled
        public String emailContent;
        @AuraEnabled
        public String emailSubject;
        @AuraEnabled
        public String recipientType;
        @AuraEnabled
        public String targetObjectType;
    }

    /**
     * @description Wrapper class for merge field data
     */
    private class MergeFieldData {
        public String value;
        public String label;
        public String type;
        public String icon;
    }

    /**
     * @description Gets available merge fields based on recipient and target object types
     * @param recipientType Type of recipient (User, Contact)
     * @param targetObjectType Type of target record (Policy, Account, etc.)
     * @return List<Map<String, Object>> List of merge fields with metadata
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getMergeFields(String recipientType, String targetObjectType) {
        List<Map<String, Object>> mergeFields = new List<Map<String, Object>>();

        try {
            // Add recipient fields
            if (recipientType == 'User') {
                mergeFields.addAll(getUserMergeFields());
            } else if (recipientType == 'Contact') {
                mergeFields.addAll(getContactMergeFields());
            }

            // Add target object fields
            if (targetObjectType == 'Policy') {
                mergeFields.addAll(getPolicyMergeFields());
            } else if (targetObjectType == 'Account') {
                mergeFields.addAll(getAccountMergeFields());
            }

            // Add common system fields
            mergeFields.addAll(getSystemMergeFields());
        } catch (Exception e) {
            throw new AuraHandledException('Failed to load merge fields: ' + e.getMessage());
        }

        return mergeFields;
    }

    /**
     * @description Creates a new email template
     * @param templateName Name of the template
     * @param templateDescription Description of the template
     * @param emailContent HTML content of the email
     * @param emailSubject Subject line of the email
     * @param recipientType Type of recipient (Contact, User, etc.)
     * @param targetObjectType Type of target object (Policy, Account, etc.)
     * @return String ID of the created template
     */
    @AuraEnabled
    public static String createEmailTemplate(
        String templateName,
        String templateDescription,
        String emailContent,
        String emailSubject,
        String recipientType,
        String targetObjectType
    ) {
        try {
            // Validate input data
            if (String.isBlank(templateName)) {
                throw new AuraHandledException('Template name is required');
            }
            if (String.isBlank(emailContent)) {
                throw new AuraHandledException('Email content is required');
            }
            // Check if user has permission to create email templates
            if (!Schema.sObjectType.EmailTemplate.isCreateable()) {
                throw new AuraHandledException('Insufficient permissions to create email templates');
            }

            // Check for duplicate template names
            List<EmailTemplate> existingTemplates = [
                SELECT Id
                FROM EmailTemplate
                WHERE Name = :templateName
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            if (!existingTemplates.isEmpty()) {
                throw new AuraHandledException(
                    'A template with this name already exists. Please choose a different name.'
                );
            }

            // Create email template record
            String developerName = templateName.trim().replaceAll('[^a-zA-Z0-9_]', '_');
            developerName = developerName.substring(0, Math.min(developerName.length(), 80));

            // Get the Renegade Automation Templates folder
            List<Folder> automationFolders = [
                SELECT Id
                FROM Folder
                WHERE Name = 'Renegade Automation Templates' AND Type = 'Email'
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            Id folderId;
            if (automationFolders.isEmpty()) {
                // If folder doesn't exist, try to find the default email templates folder
                List<Folder> defaultFolders = [
                    SELECT Id
                    FROM Folder
                    WHERE Type = 'Email'
                    WITH SECURITY_ENFORCED
                    LIMIT 1
                ];
                if (defaultFolders.isEmpty()) {
                    throw new AuraHandledException('No email template folders found');
                }
                folderId = defaultFolders[0].Id;
            } else {
                folderId = automationFolders[0].Id;
            }

            EmailTemplate emailTemplate = new EmailTemplate(
                Name = templateName.trim(),
                DeveloperName = developerName,
                Description = String.isBlank(templateDescription) ? null : templateDescription.trim(),
                HtmlValue = emailContent, // Use the HTML content directly
                Body = emailContent, // Keep Body for compatibility
                IsActive = true,
                TemplateType = 'text', // Use text template type (supports HTML but doesn't require letterhead)
                Subject = String.isBlank(emailSubject) ? 'Email Template' : emailSubject.trim(),
                FolderId = folderId
            );

            insert emailTemplate;

            return emailTemplate.Id;
        } catch (DmlException e) {
            String errorMessage = 'Failed to create email template';
            if (e.getDmlType(0) == StatusCode.DUPLICATE_VALUE) {
                errorMessage = 'A template with this name already exists';
            } else if (e.getDmlType(0) == StatusCode.REQUIRED_FIELD_MISSING) {
                errorMessage = 'Required fields are missing';
            }
            throw new AuraHandledException(errorMessage);
        } catch (Exception e) {
            throw new AuraHandledException('Failed to create email template: ' + e.getMessage());
        }
    }

    /**
     * @description Gets User merge fields (for Primary Producer/Owner/Account Manager)
     * @return List<Map<String, Object>> User merge fields
     */
    private static List<Map<String, Object>> getUserMergeFields() {
        List<Map<String, Object>> fields = new List<Map<String, Object>>();

        fields.add(createMergeField(createFieldData('{!recipient.Name}', 'User Name', 'User', 'utility:user')));
        fields.add(
            createMergeField(createFieldData('{!recipient.FirstName}', 'User First Name', 'User', 'utility:user'))
        );
        fields.add(
            createMergeField(createFieldData('{!recipient.LastName}', 'User Last Name', 'User', 'utility:user'))
        );
        fields.add(createMergeField(createFieldData('{!recipient.Email}', 'User Email', 'User', 'utility:email')));
        fields.add(
            createMergeField(createFieldData('{!recipient.Phone}', 'User Phone', 'User', 'utility:phone_portrait'))
        );
        fields.add(createMergeField(createFieldData('{!recipient.Title}', 'User Title', 'User', 'utility:user')));
        fields.add(
            createMergeField(createFieldData('{!recipient.Department}', 'User Department', 'User', 'utility:building'))
        );
        fields.add(
            createMergeField(createFieldData('{!recipient.CompanyName}', 'User Company', 'User', 'utility:company'))
        );
        fields.add(
            createMergeField(
                createFieldData('{!recipient.MobilePhone}', 'User Mobile Phone', 'User', 'utility:phone_portrait')
            )
        );
        fields.add(createMergeField(createFieldData('{!recipient.Fax}', 'User Fax', 'User', 'utility:phone_portrait')));

        return fields;
    }

    /**
     * @description Gets Contact merge fields (for Primary Contact)
     * @return List<Map<String, Object>> Contact merge fields
     */
    private static List<Map<String, Object>> getContactMergeFields() {
        List<Map<String, Object>> fields = new List<Map<String, Object>>();

        fields.add(
            createMergeField(createFieldData('{!recipient.Name}', 'Contact Name', 'Contact', 'utility:contact'))
        );
        fields.add(
            createMergeField(
                createFieldData('{!recipient.FirstName}', 'Contact First Name', 'Contact', 'utility:contact')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('{!recipient.LastName}', 'Contact Last Name', 'Contact', 'utility:contact')
            )
        );
        fields.add(
            createMergeField(createFieldData('{!recipient.Email}', 'Contact Email', 'Contact', 'utility:email'))
        );
        fields.add(
            createMergeField(
                createFieldData('{!recipient.Phone}', 'Contact Phone', 'Contact', 'utility:phone_portrait')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('{!recipient.MobilePhone}', 'Contact Mobile Phone', 'Contact', 'utility:phone_portrait')
            )
        );
        fields.add(
            createMergeField(createFieldData('{!recipient.Title}', 'Contact Title', 'Contact', 'utility:contact'))
        );
        fields.add(
            createMergeField(
                createFieldData('{!recipient.Department}', 'Contact Department', 'Contact', 'utility:building')
            )
        );
        fields.add(
            createMergeField(createFieldData('{!recipient.Account.Name}', 'Account Name', 'Contact', 'utility:account'))
        );
        fields.add(
            createMergeField(createFieldData('{!recipient.Account.Type}', 'Account Type', 'Contact', 'utility:account'))
        );
        fields.add(
            createMergeField(
                createFieldData('{!recipient.Account.Industry}', 'Account Industry', 'Contact', 'utility:account')
            )
        );

        return fields;
    }

    /**
     * @description Gets Policy merge fields (VRNA__Policy__c) - Comprehensive list from actual email templates
     * @return List<Map<String, Object>> Policy merge fields
     */
    private static List<Map<String, Object>> getPolicyMergeFields() {
        List<Map<String, Object>> fields = new List<Map<String, Object>>();

        // Basic Policy Information
        fields.add(createMergeField(createFieldData('{!relatedTo.Name}', 'Policy Name', 'Policy', 'utility:policy')));
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.VRNA__Policy_Number__c}', 'Policy Number', 'Policy', 'utility:policy')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.VRNA__Policy_Type__c}', 'Policy Type', 'Policy', 'utility:policy')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.VRNA__Effective_Date__c}', 'Effective Date', 'Policy', 'utility:date_time')
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Expiration_Date__c}',
                    'Expiration Date',
                    'Policy',
                    'utility:date_time'
                )
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Days_Until_Expired__c}',
                    'Days Until Expired',
                    'Policy',
                    'utility:date_time'
                )
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Policy_Issuing_State_picklist__c}',
                    'Policy Issuing State',
                    'Policy',
                    'utility:location'
                )
            )
        );

        // Carrier Information
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Issuing_Carrier__r.Name}',
                    'Issuing Carrier',
                    'Policy',
                    'utility:company'
                )
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Issuing_Carrier__r.Phone}',
                    'Carrier Phone',
                    'Policy',
                    'utility:phone_portrait'
                )
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Billing_Company__r.Name}',
                    'Billing Company',
                    'Policy',
                    'utility:company'
                )
            )
        );

        // Agency Information
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.Agency_Phones__c}', 'Agency Phone', 'Policy', 'utility:phone_portrait')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.Agency_Timings__c}', 'Agency Hours', 'Policy', 'utility:date_time')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.VRNA__Department__c}', 'Department', 'Policy', 'utility:building')
            )
        );
        fields.add(
            createMergeField(createFieldData('{!relatedTo.VRNA__Branch__c}', 'Branch', 'Policy', 'utility:building'))
        );

        // Financial Information
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.VRNA__Premium_Amount__c}', 'Premium Amount', 'Policy', 'utility:currency')
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Coverage_Amount__c}',
                    'Coverage Amount',
                    'Policy',
                    'utility:currency'
                )
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Initial_Premium_Amount__c}',
                    'Initial Premium Amount',
                    'Policy',
                    'utility:currency'
                )
            )
        );
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.Payment_Type__c}', 'Payment Type', 'Policy', 'utility:currency')
            )
        );

        // Account Information (via Policy → Account relationship)
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.VRNA__Account__r.Name}', 'Account Name', 'Policy', 'utility:account')
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Account__r.VRNA__First_Name__c}',
                    'Account First Name',
                    'Policy',
                    'utility:contact'
                )
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Account__r.Insured_App_Link__c}',
                    'Insured App Link',
                    'Policy',
                    'utility:link'
                )
            )
        );

        // Primary Producer Information
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Primary_Producer__r.Name}',
                    'Primary Producer Name',
                    'Policy',
                    'utility:user'
                )
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Primary_Producer__r.FirstName}',
                    'Primary Producer First Name',
                    'Policy',
                    'utility:user'
                )
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Primary_Producer__r.Email}',
                    'Primary Producer Email',
                    'Policy',
                    'utility:email'
                )
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Primary_Producer__r.Phone}',
                    'Primary Producer Phone',
                    'Policy',
                    'utility:phone_portrait'
                )
            )
        );

        // Account Manager Information
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Account_Manager__r.Name}',
                    'Account Manager Name',
                    'Policy',
                    'utility:user'
                )
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Account_Manager__r.Email}',
                    'Account Manager Email',
                    'Policy',
                    'utility:email'
                )
            )
        );

        // Policy Owner Information
        fields.add(
            createMergeField(createFieldData('{!relatedTo.Owner.Name}', 'Policy Owner', 'Policy', 'utility:user'))
        );
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.Owner.FirstName}', 'Owner First Name', 'Policy', 'utility:user')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.Owner.LastName}', 'Owner Last Name', 'Policy', 'utility:user')
            )
        );
        fields.add(
            createMergeField(createFieldData('{!relatedTo.Owner.Email}', 'Owner Email', 'Policy', 'utility:email'))
        );
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.Owner.Phone}', 'Owner Phone', 'Policy', 'utility:phone_portrait')
            )
        );

        // Prior Policy Information
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Prior_Expired_Policy__c}',
                    'Prior Expired Policy ID',
                    'Policy',
                    'utility:policy'
                )
            )
        );
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c}',
                    'Prior Policy Premium',
                    'Policy',
                    'utility:currency'
                )
            )
        );

        // Superseded Policy Information
        fields.add(
            createMergeField(
                createFieldData(
                    '{!relatedTo.VRNA__Superseded_By__r.Outreach_URL__c}',
                    'Superseded Policy Outreach URL',
                    'Policy',
                    'utility:link'
                )
            )
        );

        // Additional Policy Fields
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.Online_Request_Url__c}', 'Online Request URL', 'Policy', 'utility:link')
            )
        );
        fields.add(createMergeField(createFieldData('{!relatedTo.Id}', 'Policy ID', 'Policy', 'utility:policy')));

        return fields;
    }

    /**
     * @description Gets Account merge fields (when target object is Account)
     * @return List<Map<String, Object>> Account merge fields
     */
    private static List<Map<String, Object>> getAccountMergeFields() {
        List<Map<String, Object>> fields = new List<Map<String, Object>>();

        fields.add(
            createMergeField(createFieldData('{!relatedTo.Name}', 'Account Name', 'Account', 'utility:account'))
        );
        fields.add(
            createMergeField(createFieldData('{!relatedTo.Type}', 'Account Type', 'Account', 'utility:account'))
        );
        fields.add(
            createMergeField(createFieldData('{!relatedTo.Industry}', 'Industry', 'Account', 'utility:account'))
        );
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.Phone}', 'Account Phone', 'Account', 'utility:phone_portrait')
            )
        );
        fields.add(createMergeField(createFieldData('{!relatedTo.Website}', 'Website', 'Account', 'utility:link')));
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.BillingStreet}', 'Billing Street', 'Account', 'utility:location')
            )
        );
        fields.add(
            createMergeField(createFieldData('{!relatedTo.BillingCity}', 'Billing City', 'Account', 'utility:location'))
        );
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.BillingState}', 'Billing State', 'Account', 'utility:location')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.BillingPostalCode}', 'Billing Postal Code', 'Account', 'utility:location')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('{!relatedTo.BillingCountry}', 'Billing Country', 'Account', 'utility:location')
            )
        );
        fields.add(
            createMergeField(createFieldData('{!relatedTo.Owner.Name}', 'Account Owner', 'Account', 'utility:user'))
        );
        fields.add(
            createMergeField(createFieldData('{!relatedTo.Owner.Email}', 'Owner Email', 'Account', 'utility:email'))
        );

        return fields;
    }

    /**
     * @description Gets system merge fields
     * @return List<Map<String, Object>> System merge fields
     */
    private static List<Map<String, Object>> getSystemMergeFields() {
        List<Map<String, Object>> fields = new List<Map<String, Object>>();

        fields.add(
            createMergeField(createFieldData('{!$System.Today}', 'Today\'s Date', 'System', 'utility:date_time'))
        );
        fields.add(
            createMergeField(createFieldData('{!$System.Now}', 'Current Date/Time', 'System', 'utility:date_time'))
        );
        fields.add(
            createMergeField(createFieldData('{!$Organization.Name}', 'Organization Name', 'System', 'utility:company'))
        );
        fields.add(
            createMergeField(
                createFieldData('{!$Organization.Address}', 'Organization Address', 'System', 'utility:location')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('{!$Organization.Phone}', 'Organization Phone', 'System', 'utility:phone_portrait')
            )
        );
        fields.add(createMergeField(createFieldData('{!$User.Name}', 'Current User Name', 'System', 'utility:user')));
        fields.add(
            createMergeField(createFieldData('{!$User.FirstName}', 'Current User First Name', 'System', 'utility:user'))
        );
        fields.add(
            createMergeField(createFieldData('{!$User.LastName}', 'Current User Last Name', 'System', 'utility:user'))
        );
        fields.add(
            createMergeField(createFieldData('{!$User.Email}', 'Current User Email', 'System', 'utility:email'))
        );

        return fields;
    }

    /**
     * @description Creates a merge field map
     * @param fieldData MergeFieldData object containing field information
     * @return Map<String, Object> Merge field map
     */
    private static Map<String, Object> createMergeField(MergeFieldData fieldData) {
        Map<String, Object> field = new Map<String, Object>();
        field.put('value', fieldData.value);
        field.put('label', fieldData.label);
        field.put('type', fieldData.type);
        field.put('icon', fieldData.icon);
        return field;
    }

    /**
     * @description Helper method to create MergeFieldData object
     * @param value Field API name
     * @param label Field label
     * @param type Field type/category
     * @param icon Icon name
     * @return MergeFieldData Merge field data object
     */
    private static MergeFieldData createFieldData(String value, String label, String type, String icon) {
        MergeFieldData fieldData = new MergeFieldData();
        fieldData.value = value;
        fieldData.label = label;
        fieldData.type = type;
        fieldData.icon = icon;
        return fieldData;
    }

    /**
     * Merge template content with default template wrapper
     * @param body Email body content
     * @param subject Email subject
     * @return String Processed HTML content
     */
    @AuraEnabled(cacheable=false)
    public static String mergeTemplate(String body, String subject) {
        try {
            if (!Schema.sObjectType.EmailTemplate.isAccessible()) {
                throw new AuraHandledException('You do not have access to EmailTemplate records');
            }
            EmailTemplate defaultTemplate = [
                SELECT Id, HtmlValue
                FROM EmailTemplate
                WHERE DeveloperName = 'Renegade_Email_Template'
            ];
            if (defaultTemplate != null) {
                // Always use the template wrapper for consistent preview
                String processedBody = body;
                Boolean hasImages = Pattern.compile('<img[^>]*>').matcher(body).find();
                if (hasImages) {
                    // Remove images if present
                    processedBody = body.replaceAll('<img[^>]*>', '');
                }
                return defaultTemplate.HtmlValue.replace('body-here', processedBody).replace('subject-here', subject);
            }
            return body;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}

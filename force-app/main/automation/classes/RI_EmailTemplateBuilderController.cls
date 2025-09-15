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
            System.debug('Error getting merge fields: ' + e.getMessage());
            throw new AuraHandledException('Failed to load merge fields: ' + e.getMessage());
        }

        return mergeFields;
    }

    /**
     * @description Creates a new email template
     * @param templateData EmailTemplateData object containing template information
     * @return String ID of the created template
     */
    @AuraEnabled
    public static String createEmailTemplate(EmailTemplateData templateData) {
        try {
            // Validate input data
            if (templateData == null) {
                throw new AuraHandledException('Template data is required');
            }

            if (String.isBlank(templateData.templateName)) {
                throw new AuraHandledException('Template name is required');
            }

            if (String.isBlank(templateData.emailContent)) {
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
                WHERE Name = :templateData.templateName
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            if (!existingTemplates.isEmpty()) {
                throw new AuraHandledException(
                    'A template with this name already exists. Please choose a different name.'
                );
            }

            // Create email template record
            String developerName = templateData.templateName.trim().replaceAll('[^a-zA-Z0-9_]', '_');
            developerName = developerName.substring(0, Math.min(developerName.length(), 80));

            // Get the Renegade Automation Templates folder
            List<Folder> automationFolders = [
                SELECT Id
                FROM Folder
                WHERE Name = 'Renegade Automation Templates' AND Type = 'Email'
                WITH SECURITY_ENFORCED
                LIMIT 1
            ];

            if (automationFolders.isEmpty()) {
                throw new AuraHandledException('Email template folder not found');
            }

            EmailTemplate emailTemplate = new EmailTemplate(
                Name = templateData.templateName.trim(),
                DeveloperName = developerName,
                Description = String.isBlank(templateData.templateDescription)
                    ? null
                    : templateData.templateDescription.trim(),
                Body = templateData.emailContent,
                IsActive = true,
                TemplateType = 'text',
                Subject = 'Email Template',
                FolderId = automationFolders[0].Id
            );

            insert emailTemplate;

            return emailTemplate.Id;
        } catch (DmlException e) {
            System.debug('DML Error creating email template: ' + e.getMessage());
            String errorMessage = 'Failed to create email template';
            if (e.getDmlType(0) == StatusCode.DUPLICATE_VALUE) {
                errorMessage = 'A template with this name already exists';
            } else if (e.getDmlType(0) == StatusCode.REQUIRED_FIELD_MISSING) {
                errorMessage = 'Required fields are missing';
            }
            throw new AuraHandledException(errorMessage);
        } catch (Exception e) {
            System.debug('Error creating email template: ' + e.getMessage());
            throw new AuraHandledException('Failed to create email template: ' + e.getMessage());
        }
    }

    /**
     * @description Gets User merge fields
     * @return List<Map<String, Object>> User merge fields
     */
    private static List<Map<String, Object>> getUserMergeFields() {
        List<Map<String, Object>> fields = new List<Map<String, Object>>();

        fields.add(createMergeField(createFieldData('User.Name', 'User Name', 'User', 'utility:user')));
        fields.add(createMergeField(createFieldData('User.FirstName', 'User First Name', 'User', 'utility:user')));
        fields.add(createMergeField(createFieldData('User.LastName', 'User Last Name', 'User', 'utility:user')));
        fields.add(createMergeField(createFieldData('User.Email', 'User Email', 'User', 'utility:email')));
        fields.add(createMergeField(createFieldData('User.Phone', 'User Phone', 'User', 'utility:phone_portrait')));
        fields.add(createMergeField(createFieldData('User.Title', 'User Title', 'User', 'utility:user')));
        fields.add(createMergeField(createFieldData('User.Department', 'User Department', 'User', 'utility:building')));
        fields.add(createMergeField(createFieldData('User.CompanyName', 'User Company', 'User', 'utility:company')));

        return fields;
    }

    /**
     * @description Gets Contact merge fields
     * @return List<Map<String, Object>> Contact merge fields
     */
    private static List<Map<String, Object>> getContactMergeFields() {
        List<Map<String, Object>> fields = new List<Map<String, Object>>();

        fields.add(createMergeField(createFieldData('Contact.Name', 'Contact Name', 'Contact', 'utility:contact')));
        fields.add(
            createMergeField(createFieldData('Contact.FirstName', 'Contact First Name', 'Contact', 'utility:contact'))
        );
        fields.add(
            createMergeField(createFieldData('Contact.LastName', 'Contact Last Name', 'Contact', 'utility:contact'))
        );
        fields.add(createMergeField(createFieldData('Contact.Email', 'Contact Email', 'Contact', 'utility:email')));
        fields.add(
            createMergeField(createFieldData('Contact.Phone', 'Contact Phone', 'Contact', 'utility:phone_portrait'))
        );
        fields.add(createMergeField(createFieldData('Contact.Title', 'Contact Title', 'Contact', 'utility:contact')));
        fields.add(
            createMergeField(createFieldData('Contact.Account.Name', 'Account Name', 'Contact', 'utility:account'))
        );

        return fields;
    }

    /**
     * @description Gets Policy merge fields
     * @return List<Map<String, Object>> Policy merge fields
     */
    private static List<Map<String, Object>> getPolicyMergeFields() {
        List<Map<String, Object>> fields = new List<Map<String, Object>>();

        fields.add(createMergeField(createFieldData('Policy.Name', 'Policy Name', 'Policy', 'utility:policy')));
        fields.add(
            createMergeField(createFieldData('Policy.PolicyNumber', 'Policy Number', 'Policy', 'utility:policy'))
        );
        fields.add(
            createMergeField(createFieldData('Policy.EffectiveDate', 'Effective Date', 'Policy', 'utility:date_time'))
        );
        fields.add(
            createMergeField(createFieldData('Policy.ExpirationDate', 'Expiration Date', 'Policy', 'utility:date_time'))
        );
        fields.add(createMergeField(createFieldData('Policy.Status', 'Policy Status', 'Policy', 'utility:policy')));
        fields.add(
            createMergeField(createFieldData('Policy.PremiumAmount', 'Premium Amount', 'Policy', 'utility:currency'))
        );
        fields.add(
            createMergeField(createFieldData('Policy.CoverageAmount', 'Coverage Amount', 'Policy', 'utility:currency'))
        );
        fields.add(
            createMergeField(createFieldData('Policy.Account.Name', 'Insured Name', 'Policy', 'utility:account'))
        );
        fields.add(createMergeField(createFieldData('Policy.Agent.Name', 'Agent Name', 'Policy', 'utility:user')));

        return fields;
    }

    /**
     * @description Gets Account merge fields
     * @return List<Map<String, Object>> Account merge fields
     */
    private static List<Map<String, Object>> getAccountMergeFields() {
        List<Map<String, Object>> fields = new List<Map<String, Object>>();

        fields.add(createMergeField(createFieldData('Account.Name', 'Account Name', 'Account', 'utility:account')));
        fields.add(createMergeField(createFieldData('Account.Type', 'Account Type', 'Account', 'utility:account')));
        fields.add(createMergeField(createFieldData('Account.Industry', 'Industry', 'Account', 'utility:account')));
        fields.add(
            createMergeField(createFieldData('Account.Phone', 'Account Phone', 'Account', 'utility:phone_portrait'))
        );
        fields.add(createMergeField(createFieldData('Account.Website', 'Website', 'Account', 'utility:link')));
        fields.add(
            createMergeField(createFieldData('Account.BillingStreet', 'Billing Street', 'Account', 'utility:location'))
        );
        fields.add(
            createMergeField(createFieldData('Account.BillingCity', 'Billing City', 'Account', 'utility:location'))
        );
        fields.add(
            createMergeField(createFieldData('Account.BillingState', 'Billing State', 'Account', 'utility:location'))
        );
        fields.add(
            createMergeField(
                createFieldData('Account.BillingPostalCode', 'Billing Postal Code', 'Account', 'utility:location')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('Account.BillingCountry', 'Billing Country', 'Account', 'utility:location')
            )
        );

        return fields;
    }

    /**
     * @description Gets system merge fields
     * @return List<Map<String, Object>> System merge fields
     */
    private static List<Map<String, Object>> getSystemMergeFields() {
        List<Map<String, Object>> fields = new List<Map<String, Object>>();

        fields.add(createMergeField(createFieldData('System.Today', 'Today\'s Date', 'System', 'utility:date_time')));
        fields.add(createMergeField(createFieldData('System.Now', 'Current Date/Time', 'System', 'utility:date_time')));
        fields.add(
            createMergeField(
                createFieldData('System.Organization.Name', 'Organization Name', 'System', 'utility:company')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('System.Organization.Address', 'Organization Address', 'System', 'utility:location')
            )
        );
        fields.add(
            createMergeField(
                createFieldData('System.Organization.Phone', 'Organization Phone', 'System', 'utility:phone_portrait')
            )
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
}

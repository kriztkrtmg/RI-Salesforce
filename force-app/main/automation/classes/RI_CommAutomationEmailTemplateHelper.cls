/**
 * @description Helper class for Communication Automation email template operations
 * @author Binod Mishra
 * @date 2025
 */
@SuppressWarnings('PMD.CognitiveComplexity, PMD.NcssMethodCount,PMD.StdCyclomaticComplexity')
public with sharing class RI_CommAutomationEmailTemplateHelper {
    /**
     * @description Returns a list of email templates filtered by lifecycle folder
     * @param lifecycleStage The lifecycle stage to filter templates by (e.g., Prospective, Onboarding, etc.)
     * @return List<Map<String, String>> List of email templates with ID and name
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    public static List<Map<String, String>> getEmailTemplates(String lifecycleStage) {
        try {
            List<Map<String, String>> templates = new List<Map<String, String>>();

            if (!Schema.sObjectType.EmailTemplate.isAccessible() || String.isBlank(lifecycleStage)) {
                Logger.warn('User does not have access to EmailTemplate');
                return templates;
            }

            Logger.info('Filtering email templates by lifecycle stage: ' + lifecycleStage);
            Id folderId = RI_EmailTemplateFolderUtility.getFolderByLifecycleStage(lifecycleStage);

            if (folderId == null) {
                Logger.warn('No folder found for lifecycle stage: ' + lifecycleStage + ', returning empty list');
                return templates;
            }
            // Query templates with folder filter
            String query = 'SELECT Id, Name, DeveloperName, FolderId, Folder.Name FROM EmailTemplate WHERE IsActive = TRUE AND FolderId = :folderId ORDER BY Name';

            Logger.info('Email template query: ' + query);
            List<EmailTemplate> queriedTemplates = Database.query(query);
            Logger.info('Found ' + queriedTemplates.size() + ' email templates');

            for (EmailTemplate template : queriedTemplates) {
                templates.add(
                    new Map<String, String>{
                        'label' => template.Name,
                        'value' => template.Id,
                        'developerName' => template.DeveloperName
                    }
                );
            }

            return templates;
        } catch (Exception e) {
            Logger.error('Error getting email templates: ' + e.getMessage(), e);
            throw new AuraHandledException('Error getting email templates: ' + e.getMessage());
        }
    }

    /**
     * @description Builds a recipient records map for a single target record using
     *              the preloaded bulk data (accountContactsMap, producerUserMap, etc.).
     *              Used by the scheduler/email pipeline so merge fields use the correct
     *              recipient (Contact/User) for each record.
     * @param targetRecord The target record being processed
     * @param automation The communication automation configuration
     * @param bulkData Pre-loaded bulk data for the current scheduler run
     * @return Map<String, Object> Map containing 'recipientContact' or 'recipientUser' for this record
     */
    @TestVisible
    @SuppressWarnings(
        'PMD.CognitiveComplexity, PMD.CyclomaticComplexity, PMD.StdCyclomaticComplexity, PMD.AvoidDeeplyNestedIfStmts'
    )
    public static Map<String, Object> buildRecipientRecordsForTarget(
        sObject targetRecord,
        Communication_Automation__c automation,
        Map<String, Object> bulkData
    ) {
        Map<String, Object> recipientRecordsMap = new Map<String, Object>();

        if (targetRecord == null || automation == null || bulkData == null) {
            return recipientRecordsMap;
        }

        try {
            if (automation.Email_Automations__r == null || automation.Email_Automations__r.isEmpty()) {
                return recipientRecordsMap;
            }

            Map<Id, List<Contact>> accountContactsMap = (Map<Id, List<Contact>>) bulkData.get('accountContactsMap');

            Id recipientId = RI_CommAutomationEmailHelperUtils.getEmailRecipient(
                targetRecord,
                automation.Email_Automations__r[0],
                automation,
                accountContactsMap
            );

            if (recipientId == null) {
                return recipientRecordsMap;
            }

            if (recipientId.getSObjectType() == Contact.sObjectType) {
                // Prefer the flat Contact-by-Id map if present to avoid looping
                Map<Id, Contact> contactByIdMap = (Map<Id, Contact>) bulkData.get('contactByIdMap');
                if (contactByIdMap != null && contactByIdMap.containsKey(recipientId)) {
                    recipientRecordsMap.put('recipientContact', contactByIdMap.get(recipientId));
                } else if (accountContactsMap != null) {
                    // Fallback to scanning accountContactsMap if flat map is not available
                    for (List<Contact> contacts : accountContactsMap.values()) {
                        for (Contact c : contacts) {
                            if (c.Id == recipientId) {
                                recipientRecordsMap.put('recipientContact', c);
                                break;
                            }
                        }
                        if (recipientRecordsMap.containsKey('recipientContact')) {
                            break;
                        }
                    }
                }
            } else if (recipientId.getSObjectType() == User.sObjectType) {
                Map<Id, User> producerUserMap = (Map<Id, User>) bulkData.get('producerUserMap');
                Map<Id, User> accountManagerUserMap = (Map<Id, User>) bulkData.get('accountManagerUserMap');
                Map<Id, User> csrUserMap = (Map<Id, User>) bulkData.get('csrUserMap');

                if (producerUserMap != null && producerUserMap.containsKey(recipientId)) {
                    recipientRecordsMap.put('recipientUser', producerUserMap.get(recipientId));
                } else if (accountManagerUserMap != null && accountManagerUserMap.containsKey(recipientId)) {
                    recipientRecordsMap.put('recipientUser', accountManagerUserMap.get(recipientId));
                } else if (csrUserMap != null && csrUserMap.containsKey(recipientId)) {
                    recipientRecordsMap.put('recipientUser', csrUserMap.get(recipientId));
                }
            }
        } catch (Exception e) {
            Logger.warn('Error building recipient records for target: ' + e.getMessage(), e);
        }

        return recipientRecordsMap;
    }
}

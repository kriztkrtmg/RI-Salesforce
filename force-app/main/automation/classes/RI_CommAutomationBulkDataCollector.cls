/**
 * @description Helper class for collecting bulk data for automation processing
 *              Handles bulk data collection for email, task, and other automation types
 * @author Renegade
 */
public with sharing class RI_CommAutomationBulkDataCollector {
    /**
     * @description Collects all IDs and data needed for the entire scope in bulk
     * @param scope The list of target records
     * @param automation The automation configuration
     * @return Map containing all pre-queried data
     */
    public static Map<String, Object> collectBulkData(List<sObject> scope, Communication_Automation__c automation) {
        Map<String, Object> bulkData = new Map<String, Object>();

        // Analyze what data is actually needed based on automation configurations
        BulkDataRequirements requirements = analyzeDataRequirements(automation);

        if (requirements.isEmpty()) {
            return bulkData;
        }

        // Collect IDs from scope
        RI_CommAutomationDataBuilder.BulkDataIds ids = RI_CommAutomationDataBuilder.collectIdsFromScope(
            scope,
            automation
        );

        // Build user maps based on what's actually needed
        buildUserMaps(bulkData, requirements, ids);

        // Build account contacts if needed
        buildAccountContacts(bulkData, requirements, ids);

        // Build org-wide emails if needed
        buildOrgWideEmails(bulkData, requirements);

        // Build email templates if needed
        buildEmailTemplates(bulkData, requirements, ids);

        // Build recipient records if needed
        buildRecipientRecords(bulkData, requirements, scope, automation, ids);

        return bulkData;
    }

    /**
     * @description Analyzes what data is needed for the automation
     * @param automation The automation configuration
     * @return BulkDataRequirements Requirements for data collection
     */
    private static BulkDataRequirements analyzeDataRequirements(Communication_Automation__c automation) {
        BulkDataRequirements requirements = new BulkDataRequirements();

        requirements.requiredUserTypes = RI_CommAutomationAnalyzer.analyzeRequiredUserTypes(automation);
        requirements.needsAccountContacts = RI_CommAutomationAnalyzer.analyzeNeedsAccountContacts(automation);
        requirements.needsOrgWideEmails = RI_CommAutomationAnalyzer.analyzeNeedsOrgWideEmails(automation);
        requirements.needsEmailTemplates = RI_CommAutomationAnalyzer.analyzeNeedsEmailTemplates(automation);

        return requirements;
    }

    /**
     * @description Builds user maps based on requirements
     * @param bulkData The bulk data map to populate
     * @param requirements The data requirements
     * @param ids The collected IDs
     */
    private static void buildUserMaps(
        Map<String, Object> bulkData,
        BulkDataRequirements requirements,
        RI_CommAutomationDataBuilder.BulkDataIds ids
    ) {
        if (requirements.requiredUserTypes.contains('PrimaryProducer')) {
            bulkData.put('producerUserMap', RI_CommAutomationDataBuilder.buildProducerUserMap(ids.producerIds));
        }

        if (requirements.requiredUserTypes.contains('AccountManager')) {
            bulkData.put(
                'accountManagerUserMap',
                RI_CommAutomationDataBuilder.buildAccountManagerUserMap(ids.accountManagerIds)
            );
        }

        if (requirements.requiredUserTypes.contains('CSR')) {
            bulkData.put('csrUserMap', RI_CommAutomationDataBuilder.buildCSRUserMap(ids.csrIds));
        }
    }

    /**
     * @description Builds account contacts if needed
     * @param bulkData The bulk data map to populate
     * @param requirements The data requirements
     * @param ids The collected IDs
     */
    private static void buildAccountContacts(
        Map<String, Object> bulkData,
        BulkDataRequirements requirements,
        RI_CommAutomationDataBuilder.BulkDataIds ids
    ) {
        if (requirements.needsAccountContacts) {
            bulkData.put('accountContactsMap', RI_CommAutomationDataBuilder.buildAccountContactsMap(ids.accountIds));
        }
    }

    /**
     * @description Builds org-wide emails if needed
     * @param bulkData The bulk data map to populate
     * @param requirements The data requirements
     */
    private static void buildOrgWideEmails(Map<String, Object> bulkData, BulkDataRequirements requirements) {
        if (requirements.needsOrgWideEmails && Schema.sObjectType.OrgWideEmailAddress.isAccessible()) {
            bulkData.put('orgWideEmailMap', RI_CommAutomationDataBuilder.buildOrgWideEmailMap());
        }
    }

    /**
     * @description Builds email templates if needed
     * @param bulkData The bulk data map to populate
     * @param requirements The data requirements
     * @param ids The collected IDs
     */
    private static void buildEmailTemplates(
        Map<String, Object> bulkData,
        BulkDataRequirements requirements,
        RI_CommAutomationDataBuilder.BulkDataIds ids
    ) {
        if (requirements.needsEmailTemplates) {
            Logger.info(
                'Building email template map for bulk data with ' + ids.emailTemplateIds.size() + ' template IDs'
            );
            Map<Id, EmailTemplate> emailTemplateMap = RI_CommAutomationDataBuilder.buildEmailTemplateMap(
                ids.emailTemplateIds
            );
            bulkData.put('emailTemplateMap', emailTemplateMap);
            Logger.info('Added email template map to bulk data with ' + emailTemplateMap.size() + ' templates');
        } else {
            Logger.info('Email templates not needed for this automation');
        }
    }

    /**
     * @description Builds recipient records if needed
     * @param bulkData The bulk data map to populate
     * @param requirements The data requirements
     * @param scope The list of target records
     * @param automation The automation configuration
     * @param ids The collected IDs
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static void buildRecipientRecords(
        Map<String, Object> bulkData,
        BulkDataRequirements requirements,
        List<sObject> scope,
        Communication_Automation__c automation,
        RI_CommAutomationDataBuilder.BulkDataIds ids
    ) {
        if (requirements.needsEmailTemplates) {
            Logger.info('Building recipient records map for bulk data');
            Map<String, Object> recipientRecordsMap = RI_CommAutomationDataBuilder.buildRecipientRecordsMap(
                scope,
                automation,
                (Map<Id, List<Contact>>) bulkData.get('accountContactsMap')
            );

            // Add recipient records to bulk data
            if (recipientRecordsMap.containsKey('recipientContact')) {
                bulkData.put('recipientContact', recipientRecordsMap.get('recipientContact'));
                Logger.info('Added recipient contact to bulk data');
            }
            if (recipientRecordsMap.containsKey('recipientUser')) {
                bulkData.put('recipientUser', recipientRecordsMap.get('recipientUser'));
                Logger.info('Added recipient user to bulk data');
            }
        }
    }

    /**
     * @description Inner class to hold bulk data requirements
     * @author Renegade
     */
    public class BulkDataRequirements {
        public Set<String> requiredUserTypes;
        public Boolean needsAccountContacts;
        public Boolean needsOrgWideEmails;
        public Boolean needsEmailTemplates;

        /**
         * @description Constructor for BulkDataRequirements
         */
        public BulkDataRequirements() {
            this.requiredUserTypes = new Set<String>();
            this.needsAccountContacts = false;
            this.needsOrgWideEmails = false;
            this.needsEmailTemplates = false;
        }

        /**
         * @description Checks if all requirements are empty
         * @return Boolean True if no requirements are needed
         */
        public Boolean isEmpty() {
            return requiredUserTypes.isEmpty() && !needsAccountContacts && !needsOrgWideEmails && !needsEmailTemplates;
        }
    }
}

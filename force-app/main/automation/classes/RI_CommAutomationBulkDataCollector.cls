/**
 * @description Helper class for collecting bulk data for automation processing
 *              Handles bulk data collection for email, task, and other automation types
 * @author Renegade
 * @date 2025
 */
@SuppressWarnings('PMD.CognitiveComplexity')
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

        // Build SMS templates if needed
        buildSMSTemplates(bulkData, requirements, ids);

        // Build recipient records if needed
        buildRecipientRecords(bulkData, requirements, scope, automation, ids);

        // Add Account data for Policy records (and Policy Change - scope is resolved to policies)
        if (
            automation.Target_Object__c == 'VRNA__Policy__c' ||
            automation.Target_Object__c == 'VRNA__Change_Request_Endorsement__c'
        ) {
            buildAccountDataForPolicies(bulkData, scope);
            Logger.info(
                'Added Account data for ' +
                    (automation.Target_Object__c == 'VRNA__Change_Request_Endorsement__c'
                        ? 'Policy Change (policy)'
                        : 'Policy') +
                    ' records'
            );
        }

        // Log bulk data contents for debugging
        Logger.info('Bulk data keys: ' + bulkData.keySet());
        if (bulkData.containsKey('accountMap')) {
            Map<Id, Account> accountMap = (Map<Id, Account>) bulkData.get('accountMap');
            Logger.info('Account map size: ' + accountMap.size());
        }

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
        requirements.needsSMSTemplates = RI_CommAutomationAnalyzer.analyzeNeedsSMSTemplates(automation);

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
            bulkData.put('producerUserMap', RI_CommAutomationUserBuilder.buildProducerUserMap(ids.producerIds));
        }

        if (requirements.requiredUserTypes.contains('AccountManager')) {
            bulkData.put(
                'accountManagerUserMap',
                RI_CommAutomationUserBuilder.buildAccountManagerUserMap(ids.accountManagerIds)
            );
        }

        if (requirements.requiredUserTypes.contains('CSR')) {
            bulkData.put('csrUserMap', RI_CommAutomationUserBuilder.buildCSRUserMap(ids.csrIds));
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
            RI_CommAutomationDataBuilder.AccountContactsData contactsData = RI_CommAutomationDataBuilder.buildAccountContactsData(
                ids.accountIds
            );

            bulkData.put('accountContactsMap', contactsData.accountContactsMap);
            bulkData.put('contactByIdMap', contactsData.contactByIdMap);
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
     * @description Builds SMS templates if needed
     * @param bulkData The bulk data map to populate
     * @param requirements The data requirements
     * @param ids The collected IDs
     */
    private static void buildSMSTemplates(
        Map<String, Object> bulkData,
        BulkDataRequirements requirements,
        RI_CommAutomationDataBuilder.BulkDataIds ids
    ) {
        if (requirements.needsSMSTemplates) {
            Logger.info('Building SMS template map for bulk data with ' + ids.smsTemplateIds.size() + ' template IDs');
            Map<Id, SMS_Template__c> smsTemplateMap = RI_CommAutomationDataBuilder.buildSMSTemplateMap(
                ids.smsTemplateIds
            );
            bulkData.put('smsTemplateMap', smsTemplateMap);
            Logger.info('Added SMS template map to bulk data with ' + smsTemplateMap.size() + ' templates');
        } else {
            Logger.info('SMS templates not needed for this automation');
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
    @SuppressWarnings('PMD.ExcessiveParameterList, PMD.CognitiveComplexity')
    private static void buildRecipientRecords(
        Map<String, Object> bulkData,
        BulkDataRequirements requirements,
        List<sObject> scope,
        Communication_Automation__c automation,
        RI_CommAutomationDataBuilder.BulkDataIds ids
    ) {
        // Build per-record recipient map for both email and SMS — SMS merge-field
        // resolution needs the same Contact/User lookup the email path uses.
        if (requirements.needsEmailTemplates || requirements.needsSMSTemplates) {
            Logger.info('Building recipient records map for bulk data');
            // Build a per-record recipient map so we can resolve the correct
            // recipient for each record without looping at send time.
            Map<Id, Map<String, Object>> recipientRecordsByRecordId = new Map<Id, Map<String, Object>>();
            for (sObject record : scope) {
                if (record == null || record.get('Id') == null) {
                    continue;
                }
                Map<String, Object> perRecordMap = RI_CommAutomationEmailTemplateHelper.buildRecipientRecordsForTarget(
                    record,
                    automation,
                    bulkData
                );
                if (perRecordMap != null && !perRecordMap.isEmpty()) {
                    recipientRecordsByRecordId.put((Id) record.get('Id'), perRecordMap);
                }
            }
            bulkData.put('recipientRecordsByRecordId', recipientRecordsByRecordId);
            Logger.info(
                'Added recipientRecordsByRecordId to bulk data for ' + recipientRecordsByRecordId.size() + ' records'
            );
        }
    }

    /**
     * @description Builds Account data for Policy records
     * @param bulkData The bulk data map to populate
     * @param scope The list of target records
     */
    @SuppressWarnings('PMD.ApexSOQLInjection')
    private static void buildAccountDataForPolicies(Map<String, Object> bulkData, List<sObject> scope) {
        Set<Id> accountIds = new Set<Id>();

        // Collect Account IDs from Policy records
        for (sObject record : scope) {
            if (record.get('VRNA__Account__c') != null) {
                accountIds.add((Id) record.get('VRNA__Account__c'));
            }
        }

        if (!accountIds.isEmpty()) {
            // Query Account records with dynamic fields
            String accountFields = RI_CommAutomationDataBuilder.buildDynamicFieldList('Account');
            String accountQuery = 'SELECT ' + accountFields + ' FROM Account WHERE Id IN :accountIds';

            try {
                List<Account> accounts = Database.query(accountQuery);
                Map<Id, Account> accountMap = new Map<Id, Account>(accounts);
                bulkData.put('accountMap', accountMap);
                Logger.info('Added ' + accounts.size() + ' Account records to bulk data');
            } catch (Exception e) {
                Logger.warn('Error building Account data: ' + e.getMessage());
            }
        }
    }

    /**
     * @description Inner class to hold bulk data requirements
     * @author Renegade
     * @date 2025
     */
    public class BulkDataRequirements {
        public Set<String> requiredUserTypes;
        public Boolean needsAccountContacts;
        public Boolean needsOrgWideEmails;
        public Boolean needsEmailTemplates;
        public Boolean needsSMSTemplates;

        /**
         * @description Constructor for BulkDataRequirements
         */
        public BulkDataRequirements() {
            this.requiredUserTypes = new Set<String>();
            this.needsAccountContacts = false;
            this.needsOrgWideEmails = false;
            this.needsEmailTemplates = false;
            this.needsSMSTemplates = false;
        }

        /**
         * @description Checks if all requirements are empty
         * @return Boolean True if no requirements are needed
         */
        public Boolean isEmpty() {
            return requiredUserTypes.isEmpty() &&
                !needsAccountContacts &&
                !needsOrgWideEmails &&
                !needsEmailTemplates &&
                !needsSMSTemplates;
        }
    }
}

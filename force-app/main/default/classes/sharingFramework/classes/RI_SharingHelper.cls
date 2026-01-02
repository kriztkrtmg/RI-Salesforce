/**
 * @description Helper class for sharing operations - provides static methods for trigger handlers
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
public with sharing class RI_SharingHelper {
    /**
     * @description Shares Account records with agency members
     * @param accounts The list of Account records
     */
    public static void shareAccountsWithAgencyMembers(List<Account> accounts) {
        List<SObject> records = accounts != null ? (List<SObject>) accounts : null;
        new AgencyMemberSharingOperation('shareAccountsWithAgencyMembers', 'accounts', records).execute();
    }

    /**
     * @description Shares Policy records with agency members
     * @param policies The list of Policy records
     */
    public static void sharePoliciesWithAgencyMembers(List<VRNA__Policy__c> policies) {
        List<SObject> records = policies != null ? (List<SObject>) policies : null;
        new AgencyMemberSharingOperation('sharePoliciesWithAgencyMembers', 'policies', records).execute();
    }

    /**
     * @description Shares Policy record with Account Owner if different from Policy Owner
     * @param policies The list of Policy records
     */
    public static void sharePolicyRecordWithAccountOwner(List<VRNA__Policy__c> policies) {
        new PolicyAccountOwnerSharingOperation(policies).execute();
    }

    /**
     * @description Shares IBLF records with agency members
     * @param iblfs The list of IBLF records
     */
    public static void shareIBLFWithAgencyMembers(List<Inbound_Lead_Form__c> iblfs) {
        List<SObject> records = iblfs != null ? (List<SObject>) iblfs : null;
        new AgencyMemberSharingOperation('shareIBLFWithAgencyMembers', 'IBLF records', records).execute();
    }

    /**
     * @description Shares Partner records with agency members
     * @param partners The list of Partner records
     */
    public static void sharePartnersWithAgencyMembers(List<Partner__c> partners) {
        List<SObject> records = partners != null ? (List<SObject>) partners : null;
        new AgencyMemberSharingOperation('sharePartnersWithAgencyMembers', 'partner records', records).execute();
    }

    /**
     * @description Inner class to handle agency member sharing operations
     */
    private class AgencyMemberSharingOperation {
        /**
         * @description The name of the method
         */
        private String methodName;
        /**
         * @description The type of the records
         */
        private String recordType;
        /**
         * @description The list of records to share
         */
        private List<SObject> records;

        /**
         * @description Constructor for AgencyMemberSharingOperation
         * @param methodName The name of the method
         * @param recordType The type of the records
         * @param records The list of records to share
         */
        public AgencyMemberSharingOperation(String methodName, String recordType, List<SObject> records) {
            this.methodName = methodName;
            this.recordType = recordType;
            this.records = records;
        }

        /**
         * @description Executes the sharing operation
         */
        public void execute() {
            try {
                logEntry();
                if (records == null || records.isEmpty()) {
                    return;
                }
                RI_SharingService.shareRecordsWithAgencyMembers(records);
            } catch (Exception ex) {
                logError(ex);
                throw ex;
            }
        }

        /**
         * @description Logs the entry
         */
        private void logEntry() {
            Integer count = records != null ? records.size() : 0;
            Logger.info('RI_SharingHelper.' + methodName + '() - Processing ' + count + ' ' + recordType);
        }

        /**
         * @description Logs the error
         * @param ex The exception
         */
        private void logError(Exception ex) {
            Logger.error(
                'RI_SharingHelper.' +
                    methodName +
                    '() - Error: ' +
                    ex.getMessage() +
                    ', Stack Trace: ' +
                    ex.getStackTraceString()
            );
        }
    }

    /**
     * @description Inner class to handle policy-account owner sharing operations
     */
    private with sharing class PolicyAccountOwnerSharingOperation {
        private String methodName = 'sharePolicyRecordWithAccountOwner';
        private List<VRNA__Policy__c> policies;

        /**
         * @description Constructor for PolicyAccountOwnerSharingOperation
         * @param policies The list of policies to process
         */
        public PolicyAccountOwnerSharingOperation(List<VRNA__Policy__c> policies) {
            this.policies = policies;
        }

        /**
         * @description Executes the sharing operation
         */
        public void execute() {
            try {
                logEntry();
                if (policies == null || policies.isEmpty()) {
                    return;
                }
                processSharing();
            } catch (Exception ex) {
                logError(ex);
                throw ex;
            }
        }

        /**
         * @description Processes the sharing operation
         */
        private void processSharing() {
            Set<Id> accountIds = collectAccountIds();
            if (accountIds.isEmpty()) {
                return;
            }

            AccountOwnerQuery query = new AccountOwnerQuery();
            Map<Id, Id> accountToOwnerMap = query.getOwnerMap(accountIds);
            List<SObject> shares = buildPolicyShares(accountToOwnerMap);

            if (!shares.isEmpty()) {
                RI_ShareRecordInserter.insertShares(shares);
            }
        }

        /**
         * @description Collects the account IDs
         * @return Set<Id> The set of account IDs
         */
        private Set<Id> collectAccountIds() {
            Set<Id> accountIds = new Set<Id>();
            for (VRNA__Policy__c policy : policies) {
                if (policy.VRNA__Account__c != null) {
                    accountIds.add(policy.VRNA__Account__c);
                }
            }
            return accountIds;
        }

        /**
         * @description Builds the policy shares
         * @param accountToOwnerMap The map of account IDs to owner IDs
         * @return List<SObject> The list of policy shares
         */
        private List<SObject> buildPolicyShares(Map<Id, Id> accountToOwnerMap) {
            RI_PolicyShareBuilder builder = new RI_PolicyShareBuilder();
            List<SObject> shares = new List<SObject>();

            for (VRNA__Policy__c policy : policies) {
                Id accountOwnerId = accountToOwnerMap.get(policy.VRNA__Account__c);
                if (accountOwnerId != null && accountOwnerId != policy.OwnerId) {
                    shares.add(builder.buildShare(policy.Id, accountOwnerId, RI_SharingConfig.ACCESS_LEVEL_EDIT));
                }
            }
            return shares;
        }

        /**
         * @description Logs the entry
         */
        private void logEntry() {
            Integer count = policies != null ? policies.size() : 0;
            Logger.info('RI_SharingHelper.' + methodName + '() - Processing ' + count + ' policies');
        }

        /**
         * @description Logs the error
         * @param ex The exception
         */
        private void logError(Exception ex) {
            Logger.error(
                'RI_SharingHelper.' +
                    methodName +
                    '() - Error: ' +
                    ex.getMessage() +
                    ', Stack Trace: ' +
                    ex.getStackTraceString()
            );
        }
    }

    /**
     * @description Inner class for querying account owners with proper sharing context
     */
    private with sharing class AccountOwnerQuery {
        /**
         * @description Gets a map of account IDs to owner IDs
         * @param accountIds The set of account IDs to query
         * @return Map<Id, Id> Map of account ID to owner ID
         */
        public Map<Id, Id> getOwnerMap(Set<Id> accountIds) {
            Map<Id, Id> accountToOwnerMap = new Map<Id, Id>();
            for (Account account : [
                SELECT Id, OwnerId
                FROM Account
                WHERE Id IN :accountIds
                WITH SYSTEM_MODE
            ]) {
                accountToOwnerMap.put(account.Id, account.OwnerId);
            }
            return accountToOwnerMap;
        }
    }
}

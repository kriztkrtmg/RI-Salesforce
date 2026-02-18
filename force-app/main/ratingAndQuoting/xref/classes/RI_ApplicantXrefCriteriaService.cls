/**
 * @description Singleton service class responsible for managing Applicant Xref Criteria operations.
 *              Handles upsert operations (create or patch) based on the criteria model.
 * 
 * UPSERT RULES:
 * 1. For an Account Id, there can be multiple distinct Policy Types
 * 2. If no existing record for AccountId + PolicyType -> CREATE
 * 3. If existing record AND superseding policy IDs provided -> PATCH (add superseding + new policy)
 * 4. If existing record AND same policy IDs -> return existing (no action needed)
 * 5. If existing record AND different policy IDs (no superseding) -> PATCH (add new policy ID)
 * 
 * @group Rating and Quoting - Xref
 */
public with sharing class RI_ApplicantXrefCriteriaService {
    
    // Singleton instance
    private static RI_ApplicantXrefCriteriaService instance;
    
    /**
     * @description Private constructor enforcing singleton pattern
     */
    @SuppressWarnings('PMD.EmptyStatementBlock')
    private RI_ApplicantXrefCriteriaService() {
        // Intentionally empty - singleton pattern
    }
    
    /**
     * @description Gets the singleton instance of the service
     * @return RI_ApplicantXrefCriteriaService The singleton instance
     */
    public static RI_ApplicantXrefCriteriaService getInstance() {
        if (instance == null) {
            instance = new RI_ApplicantXrefCriteriaService();
        }
        return instance;
    }
    
    /**
     * @description Result wrapper for service operations
     */
    public class OperationResult {
        /** @description Indicates whether the operation completed successfully */
        @AuraEnabled public Boolean success { get; set; }
        /** @description Message describing the outcome of the operation */
        @AuraEnabled public String message { get; set; }
        /** @description The ID of the primary Xref Criteria record affected */
        @AuraEnabled public String xrefId { get; set; }
        /** @description The primary Xref Criteria record affected by the operation */
        @AuraEnabled public RI_Applicant_Xref_Criteria__c record { get; set; }
        /** @description List of all Xref Criteria records affected by the operation */
        @AuraEnabled public List<RI_Applicant_Xref_Criteria__c> records { get; set; }
        
        /**
         * @description Initializes a new OperationResult with default values
         */
        public OperationResult() {
            this.success = false;
            this.records = new List<RI_Applicant_Xref_Criteria__c>();
        }
    }
    
    /**
     * @description Single entry point that automatically determines whether to CREATE or PATCH.
     *              Logic:
     *              - If no existing record for AccountId + PolicyType -> CREATE
     *              - If existing record AND superseding policy IDs provided -> PATCH (add superseding + new policy)
     *              - If existing record AND same policy IDs -> return existing (no action needed)
     *              - If existing record AND different policy IDs (no superseding) -> PATCH (add new policy ID)
     * @param criteria The DTO containing the criteria information
     * @return OperationResult The result of the upsert operation
     */
    public OperationResult upsertXrefCriteria(RI_ApplicantXrefCriteriaDto criteria) {
        OperationResult result = new OperationResult();
        
        // Validate input
        if (criteria == null || !criteria.isValidForCreate()) {
            result.message = 'Invalid criteria: AccountId, PolicyIds, and PolicyTypes are required';
            return result;
        }
        
        try {
            List<RI_Applicant_Xref_Criteria__c> recordsToInsert = new List<RI_Applicant_Xref_Criteria__c>();
            List<RI_Applicant_Xref_Criteria__c> recordsToUpdate = new List<RI_Applicant_Xref_Criteria__c>();
            
            for (String policyType : criteria.policyTypes) {
                String xrefKey = criteria.generateXrefKey(policyType);
                
                // Check if record already exists for this AccountId + PolicyType
                RI_Applicant_Xref_Criteria__c existingRecord = findByXrefKey(xrefKey);
                
                if (existingRecord != null) {
                    // Record exists - determine if we need to patch
                    Boolean needsUpdate = false;
                    
                    // Check if superseding policy IDs are provided -> PATCH scenario
                    if (criteria.supersededPolicyIds != null && !criteria.supersededPolicyIds.isEmpty()) {
                        Set<String> existingSupersededIds = new Set<String>(
                            String.isNotBlank(existingRecord.Superseded_Policy_Ids__c) 
                                ? existingRecord.Superseded_Policy_Ids__c.split(',') 
                                : new List<String>()
                        );
                        
                        for (String supersededId : criteria.supersededPolicyIds) {
                            if (!existingSupersededIds.contains(supersededId.trim())) {
                                existingSupersededIds.add(supersededId.trim());
                                needsUpdate = true;
                            }
                        }
                        
                        if (needsUpdate) {
                            existingRecord.Superseded_Policy_Ids__c = String.join(
                                new List<String>(existingSupersededIds), ','
                            );
                        }
                    }
                    
                    // Check if new policy IDs need to be added
                    if (criteria.policyIds != null && !criteria.policyIds.isEmpty()) {
                        Set<String> existingPolicyIds = new Set<String>(
                            String.isNotBlank(existingRecord.Policy_Ids__c) 
                                ? existingRecord.Policy_Ids__c.split(',') 
                                : new List<String>()
                        );
                        
                        for (String policyId : criteria.policyIds) {
                            if (!existingPolicyIds.contains(policyId.trim())) {
                                existingPolicyIds.add(policyId.trim());
                                needsUpdate = true;
                            }
                        }
                        
                        if (needsUpdate) {
                            existingRecord.Policy_Ids__c = String.join(
                                new List<String>(existingPolicyIds), ','
                            );
                        }
                    }
                    
                    if (needsUpdate) {
                        recordsToUpdate.add(existingRecord);
                    } else {
                        // No update needed - record already has all the data
                        result.success = true;
                        result.record = existingRecord;
                        result.xrefId = existingRecord.Id;
                        result.message = 'Record already exists with matching criteria';
                    }
                } else {
                    // No existing record - CREATE new one
                    RI_Applicant_Xref_Criteria__c newRecord = new RI_Applicant_Xref_Criteria__c();
                    newRecord.Account_Id__c = criteria.accountId;
                    newRecord.Policy_Ids__c = String.join(criteria.policyIds, ',');
                    newRecord.Policy_Types__c = policyType;
                    newRecord.Xref_Key__c = xrefKey;
                    newRecord.Is_Deleted__c = false;
                    
                    if (criteria.supersededPolicyIds != null && !criteria.supersededPolicyIds.isEmpty()) {
                        newRecord.Superseded_Policy_Ids__c = String.join(criteria.supersededPolicyIds, ',');
                    }
                    
                    recordsToInsert.add(newRecord);
                }
            }
            
            // Perform DML operations (CRUD enforced by 'with sharing' class modifier)
            if (!recordsToInsert.isEmpty()) {
                insert recordsToInsert;
                result.success = true;
                result.records.addAll(recordsToInsert);
                result.record = recordsToInsert[0];
                result.xrefId = recordsToInsert[0].Id;
                result.message = 'Created ' + recordsToInsert.size() + ' new Xref Criteria record(s)';
            }
            
            if (!recordsToUpdate.isEmpty()) {
                update recordsToUpdate;
                result.success = true;
                result.records.addAll(recordsToUpdate);
                if (result.record == null) {
                    result.record = recordsToUpdate[0];
                    result.xrefId = recordsToUpdate[0].Id;
                }
                String action = result.message != null ? result.message + ' and patched ' : 'Patched ';
                result.message = action + recordsToUpdate.size() + ' existing Xref Criteria record(s)';
            }
            
            if (recordsToInsert.isEmpty() && recordsToUpdate.isEmpty() && !result.success) {
                result.message = 'No records created or updated';
            }
            
        } catch (Exception e) {
            result.message = 'Error upserting Xref Criteria: ' + e.getMessage();
        }
        
        return result;
    }
    
    // ============ PRIVATE HELPER METHODS ============
    
    /**
     * @description Finds an Applicant Xref Criteria record by its unique Xref Key
     * @param xrefKey The unique key (AccountId_PolicyType)
     * @return RI_Applicant_Xref_Criteria__c The found record or null
     */
    private RI_Applicant_Xref_Criteria__c findByXrefKey(String xrefKey) {
        if (String.isBlank(xrefKey)) {
            return null;
        }
        
        List<RI_Applicant_Xref_Criteria__c> records = [
            SELECT Id, Account_Id__c, Policy_Ids__c, Policy_Types__c, 
                   Superseded_Policy_Ids__c, Xref_Key__c, Is_Deleted__c
            FROM RI_Applicant_Xref_Criteria__c
            WHERE Xref_Key__c = :xrefKey
            AND Is_Deleted__c = false
            LIMIT 1
        ];
        
        return records.isEmpty() ? null : records[0];
    }
    
    // ============ POLICY SUPERSEDING UTILITY METHODS ============
    
    /**
     * @description Extracts all prior policy IDs that were superseded by the given new policy ID,
     *              filtered by same Account ID and Policy Type.
     * @param newPolicyId The ID of the new/superseding policy
     * @param accountId The Account ID to filter by (optional, pass null to skip filter)
     * @param policyType The Policy Type to filter by (optional, pass null to skip filter)
     * @return List<String> List of prior policy IDs that match the criteria
     */
    public static List<String> getSupersededPolicyIds(Id newPolicyId, String accountId, String policyType) {
        if (newPolicyId == null) {
            return new List<String>();
        }
        
        List<String> supersededPolicyIds = new List<String>();
        String query = 'SELECT Id, Name, VRNA__Account__c, VRNA__Policy_Type__c ' +
                       'FROM VRNA__Policy__c ' +
                       'WHERE VRNA__Superseded_By__c = :newPolicyId';
        
        Map<String, Object> bindVars = new Map<String, Object>{
            'newPolicyId' => newPolicyId
        };
        
        if (String.isNotBlank(accountId)) {
            query += ' AND VRNA__Account__c = :accountId';
            bindVars.put('accountId', accountId);
        }
        
        if (String.isNotBlank(policyType)) {
            query += ' AND VRNA__Policy_Type__c = :policyType';
            bindVars.put('policyType', policyType);
        }
        
        query += ' LIMIT 200';
        
        List<VRNA__Policy__c> supersededPolicies = Database.queryWithBinds(
            query, 
            bindVars, 
            AccessLevel.USER_MODE
        );
        
        for (VRNA__Policy__c policy : supersededPolicies) {
            supersededPolicyIds.add(policy.Id);
        }
        
        return supersededPolicyIds;
    }
}

/**
 * @description Utility class for managing VRNA__PL_Coverage_Options__c records in the Quote Rush process.
 * This class provides methods to create or update PL Coverage Options records with comprehensive
 * security validation and field-level security checks. Implements defense-in-depth security
 * practices with multiple validation layers.
 *
 * Security Features:
 * - Object-level permission validation
 * - Field-level security (FLS) validation for all coverage fields
 * - Defensive permission checks at query level
 * - Comprehensive error handling with specific error messages
 *
 * Usage:
 * This class should be used whenever PL Coverage Options records need to be created or updated
 * to ensure proper security validation is performed before any DML operations.
 */
public with sharing class RI_QuoteRushPLCoverage {
    /**
     * @description Creates a new PL Coverage Options record or updates an existing one based on the policy ID.
     * This method performs comprehensive security checks before any DML operations.
     *
     * @param plCoverageRecord The PL Coverage Options record to create or update
     * @param policyId The ID of the policy to associate with the coverage record
     *
     * @throws SecurityException If user lacks necessary object or field permissions
     * @throws DmlException If DML operations fail
     *
     * @example
     * VRNA__PL_Coverage_Options__c coverage = new VRNA__PL_Coverage_Options__c();
     * coverage.VRNA__Policy__c = policyId;
     * RI_QuoteRushPLCoverage.createOrUpdate(coverage, policyId);
     */
    public static void createOrUpdate(VRNA__PL_Coverage_Options__c plCoverageRecord, Id policyId) {
        if (plCoverageRecord == null) {
            return;
        }

        validateObjectPermissions();
        validateFieldPermissions();

        List<VRNA__PL_Coverage_Options__c> existingRecords = getExistingRecords(policyId);

        if (!existingRecords.isEmpty()) {
            plCoverageRecord.Id = existingRecords[0].Id;
            update plCoverageRecord;
        } else {
            insert plCoverageRecord;
        }
    }

    /**
     * @description Validates that the current user has necessary object-level permissions
     * for VRNA__PL_Coverage_Options__c records. Checks read, create, and update permissions.
     *
     * @throws SecurityException If user lacks required object permissions
     */
    private static void validateObjectPermissions() {
        if (
            !Schema.sObjectType.VRNA__PL_Coverage_Options__c.isAccessible() ||
            !Schema.sObjectType.VRNA__PL_Coverage_Options__c.isUpdateable() ||
            !Schema.sObjectType.VRNA__PL_Coverage_Options__c.isCreateable()
        ) {
            throw new SecurityException('Insufficient permissions to access VRNA__PL_Coverage_Options__c records');
        }
    }

    /**
     * @description Validates field-level security permissions for all PL Coverage Options fields
     * that are accessed during create/update operations. Validates both read and write permissions
     * for coverage-specific fields including dwelling limits, deductibles, and liability amounts.
     *
     * @throws SecurityException If user lacks required field-level permissions
     * @throws NullPointerException If any required field does not exist on the object
     */
    private static void validateFieldPermissions() {
        // Get field map once for efficiency
        Map<String, Schema.SObjectField> fieldMap = Schema.sObjectType.VRNA__PL_Coverage_Options__c.fields.getMap();

        // Define all PL Coverage Options fields that need validation
        List<String> plCoverageOptionsFields = new List<String>{
            'VRNA__Auto_Coverages__c',
            'VRNA__Homeowners_Coverages__c',
            'VRNA__Dwelling_LimitAmount__c',
            'VRNA__OtherStructures_LimitAmount__c',
            'VRNA__PersonalProperty_LimitAmount__c',
            'VRNA__LossOfUse_LimitAmount__c',
            'VRNA__Personal_Liability_Each_Occurrence__c',
            'VRNA__Medical_Payments_Each_Person__c',
            'VRNA__Wind_Hail_Deductible__c',
            'VRNA__Annual_Hurricane_Deductible__c',
            'VRNA__Policy__c',
            'Id'
        };

        // Validate permissions for each required field
        for (String fieldName : plCoverageOptionsFields) {
            Schema.SObjectField field = fieldMap.get(fieldName);

            // Check if field exists
            if (field == null) {
                throw new SecurityException('Required field does not exist: ' + fieldName);
            }

            Schema.DescribeFieldResult fieldDescribe = field.getDescribe();

            // Check read permissions
            if (!fieldDescribe.isAccessible()) {
                throw new SecurityException('Insufficient read permissions for field: ' + fieldName);
            }

            // Check write permissions for non-system fields
            if (!fieldName.equalsIgnoreCase('Id') && !fieldDescribe.isUpdateable()) {
                throw new SecurityException('Insufficient write permissions for field: ' + fieldName);
            }
        }
    }

    /**
     * @description Retrieves existing PL Coverage Options records associated with the given policy ID.
     * Uses LIMIT 1 to ensure only one record is returned, as the business logic assumes
     * one coverage record per policy. Includes additional security checks specific to query operations.
     *
     * @param policyId The ID of the policy to search for
     *
     * @return List of existing VRNA__PL_Coverage_Options__c records (maximum 1 record)
     *
     * @throws SecurityException If user lacks permissions to query the object or required fields
     * @throws QueryException If the query fails due to invalid policy ID or other query issues
     */
    private static List<VRNA__PL_Coverage_Options__c> getExistingRecords(Id policyId) {
        // Validate query-specific permissions (defensive check in addition to main validation)
        if (!Schema.sObjectType.VRNA__PL_Coverage_Options__c.isAccessible()) {
            throw new SecurityException(
                'Insufficient object permissions to query VRNA__PL_Coverage_Options__c records'
            );
        }

        // Check field permissions for all fields being selected
        if (
            !Schema.sObjectType.VRNA__PL_Coverage_Options__c.fields.Id.isAccessible() ||
            !Schema.sObjectType.VRNA__PL_Coverage_Options__c.fields.VRNA__Policy__c.isAccessible()
        ) {
            throw new SecurityException('Insufficient field permissions to access Id or VRNA__Policy__c fields');
        }

        return [
            SELECT Id, VRNA__Policy__c
            FROM VRNA__PL_Coverage_Options__c
            WHERE VRNA__Policy__c = :policyId
            LIMIT 1
        ];
    }
}

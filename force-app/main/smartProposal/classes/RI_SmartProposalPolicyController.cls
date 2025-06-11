/**
 * @description
 * Apex controller class for handling policy-related logic in the Smart Proposal flow.
 * This class provides methods to fetch policy records based on Account associations
 * and is intended for use in Lightning components.
 *
 * TODOs:
 * - Run static code analysis using scripts/pipeline/codeScanner.sh
 * - Resolve PMD rule violations (e.g., security, documentation, structure)
 * - Implement unit tests for public methods
 */
public with sharing class RI_SmartProposalPolicyController {
    //TODO run code scanner and fix all the issues and PMD issues
    //scripts/pipeline/codeScanner.sh force-app/main/smartProposal/classes/RI_SmartProposalPolicyController.cls
    //Write unit tests for this class

    /**
     * @description
     * Retrieves a list of policy records (`VRNA__Policy__c`) associated with a given Account ID.
     * This method is cacheable and can be called from Lightning components.
     *
     * Performs a null/blank check on the Account ID before querying and returns
     * the policies sorted by creation date in descending order.
     *
     * @param accountId The ID of the Account whose related policies should be retrieved.
     * @return A list of `VRNA__Policy__c` records associated with the given Account.
     */
    @AuraEnabled(cacheable=true)
    public static List<VRNA__Policy__c> getPoliciesByAccountId(Id accountId) {
        if (String.isBlank(accountId)) {
            return new List<VRNA__Policy__c>();
        }

        // Check object- and field-level read access
        if (
            Schema.sObjectType.VRNA__Policy__c.isAccessible() &&
            Schema.sObjectType.VRNA__Policy__c.fields.Name.isAccessible() &&
            Schema.sObjectType.VRNA__Policy__c.fields.VRNA__Address_1__c.isAccessible() &&
            Schema.sObjectType.VRNA__Policy__c.fields.VRNA__Address_2__c.isAccessible() &&
            Schema.sObjectType.VRNA__Policy__c.fields.VRNA__City__c.isAccessible() &&
            Schema.sObjectType.VRNA__Policy__c.fields.VRNA__State_txt__c.isAccessible() &&
            Schema.sObjectType.VRNA__Policy__c.fields.VRNA__Postal_Code__c.isAccessible() &&
            Schema.sObjectType.VRNA__Policy__c.fields.CreatedDate.isAccessible()
        ) {
            return [
                SELECT
                    Id,
                    Name,
                    VRNA__Address_1__c,
                    VRNA__Address_2__c,
                    VRNA__City__c,
                    VRNA__State_txt__c,
                    VRNA__Postal_Code__c,
                    CreatedDate
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :accountId
                ORDER BY CreatedDate DESC
            ];
        } else {
            throw new SecurityException('User does not have read access to VRNA__Policy__c or required fields.');
        }
    }
}

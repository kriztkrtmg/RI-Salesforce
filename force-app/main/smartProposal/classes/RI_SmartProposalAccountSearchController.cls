/**
 * @description Apex controller used for searching Account records by name in the Smart Proposal flow.
 * This class is accessible from Lightning components and performs a simple search query
 * on the Account object using the provided search term.
 */
public with sharing class RI_SmartProposalAccountSearchController {
    //TODO run code scanner and fix all the issues and PMD issues
    //scripts/pipeline/codeScanner.sh force-app/main/smartProposal/classes/RI_SmartProposalAccountSearchController.cls
    //Write unit tests for this class

    /**
     * @description
     * Searches for Account records whose names match the provided search term.
     * This method is cacheable and can be called from Lightning components.
     *
     * Performs a case-insensitive partial match on the Account name and returns
     * up to 10 recently modified results.
     *
     * @param searchTerm The string used to search Account names.
     * @return A list of Account records matching the search term.
     */

    @AuraEnabled(cacheable=true)
    public static List<Account> searchAccounts(String searchTerm) {
        if (String.isBlank(searchTerm)) {
            return new List<Account>();
        }

        if (
            Schema.sObjectType.Account.isAccessible() &&
            Schema.sObjectType.Account.fields.Name.isAccessible() &&
            Schema.sObjectType.Account.fields.RecordType.isAccessible()
        ) {
            return [
                SELECT Id, Name, RecordType.Name
                FROM Account
                WHERE Name LIKE :('%' + searchTerm + '%')
                ORDER BY LastModifiedDate DESC
                LIMIT 10
            ];
        } else {
            throw new AuraHandledException('You do not have permission to read Account records.');
        }
    }
}

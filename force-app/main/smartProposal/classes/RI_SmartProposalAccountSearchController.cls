public with sharing class RI_SmartProposalAccountSearchController {
    //TODO run code scanner and fix all the issues and PMD issues
    //scripts/pipeline/codeScanner.sh force-app/main/smartProposal/classes/RI_SmartProposalAccountSearchController.cls
    //Write unit tests for this class
    @AuraEnabled(cacheable=true)
    public static List<Account> searchAccounts(String searchTerm) {
        if (String.isBlank(searchTerm)) {
            return new List<Account>();
        }

        return [
            SELECT Id, Name, RecordType.Name
            FROM Account
            WHERE Name LIKE :('%' + searchTerm + '%')
            ORDER BY LastModifiedDate DESC
            LIMIT 10
        ];
    }
}

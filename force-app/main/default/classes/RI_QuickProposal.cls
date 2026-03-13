/**
 * @description       : Helper class for QuickProposal
 * @author            : Binod
 * @last modified on  : 09-04-2025
 **/
@SuppressWarnings('PMD.NcssMethodCount, PMD.CognitiveComplexity, PMD.ApexCRUDViolation')
public with sharing class RI_QuickProposal {
    @AuraEnabled
    public static Id createAccountOrPolicy(Map<String, String> accountData) {
        try {
            Id accountId;
            if (accountData.containsKey('AccountId') && isNotNullOrEmpty((String) accountData.get('AccountId'))) {
                accountId = (Id) accountData.get('AccountId');
            } else {
                Account account = createAccount(accountData);
                if (account != null && account.Id != null) {
                    accountId = account.Id;
                }
            }
            if (accountId != null) {
                VRNA__Policy__c policy = createPolicy(accountData, accountId);
                if (policy != null && policy.Id != null) {
                    return policy.Id;
                }
            }
            return null;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating account: ' + e.getMessage());
        }
    }
    private static Account createAccount(Map<String, String> accountData) {
        Account account = new Account();
        // Populate Account fields from the input map
        if (accountData.containsKey('Name') && isNotNullOrEmpty((String) accountData.get('Name'))) {
            account.Name = (String) accountData.get('Name');
        }
        if (
            accountData.containsKey('VRNA__First_Name__c') &&
            isNotNullOrEmpty((String) accountData.get('VRNA__First_Name__c'))
        ) {
            account.VRNA__First_Name__c = (String) accountData.get('VRNA__First_Name__c').trim();
        }
        if (
            accountData.containsKey('VRNA__Last_Name__c') &&
            isNotNullOrEmpty((String) accountData.get('VRNA__Last_Name__c'))
        ) {
            account.VRNA__Last_Name__c = (String) accountData.get('VRNA__Last_Name__c').trim();
        }
        if (accountData.containsKey('Phone') && isNotNullOrEmpty((String) accountData.get('Phone'))) {
            account.Phone = (String) accountData.get('Phone').trim();
        }
        if (
            accountData.containsKey('VRNA__Cell_Phone__c') &&
            isNotNullOrEmpty((String) accountData.get('VRNA__Cell_Phone__c'))
        ) {
            account.VRNA__Cell_Phone__c = (String) accountData.get('VRNA__Cell_Phone__c'.trim());
        }
        if (accountData.containsKey('VRNA__Email__c') && isNotNullOrEmpty((String) accountData.get('VRNA__Email__c'))) {
            account.VRNA__Email__c = (String) accountData.get('VRNA__Email__c').trim();
        }
        if (
            accountData.containsKey('VRNA__Federal_TaxID__c') &&
            isNotNullOrEmpty((String) accountData.get('VRNA__Federal_TaxID__c'))
        ) {
            account.VRNA__Federal_TaxID__c = (String) accountData.get('VRNA__Federal_TaxID__c').trim();
        }
        if (
            accountData.containsKey('VRNA__Date_Business_Started__c') &&
            isNotNullOrEmpty((String) accountData.get('VRNA__Date_Business_Started__c'))
        ) {
            account.VRNA__Date_Business_Started__c = Date.valueOf(
                (String) accountData.get('VRNA__Date_Business_Started__c').trim()
            );
        }
        if (accountData.containsKey('Lob') && isNotNullOrEmpty((String) accountData.get('Lob'))) {
            account.RecordTypeId = (Id) getAccountRecordTypeIdForLOB((String) accountData.get('Lob').trim());
        }
        if (
            accountData.containsKey('VRNA__Account_Manager__c') &&
            isNotNullOrEmpty((String) accountData.get('VRNA__Account_Manager__c'))
        ) {
            account.VRNA__Account_Manager__c = (Id) accountData.get('VRNA__Account_Manager__c').trim();
        }
        if (accountData.containsKey('ShippingStreet') && isNotNullOrEmpty((String) accountData.get('ShippingStreet'))) {
            account.ShippingStreet = (String) accountData.get('ShippingStreet').trim();
            account.BillingStreet = (String) accountData.get('ShippingStreet').trim();
        }
        if (accountData.containsKey('BillingStreet') && isNotNullOrEmpty((String) accountData.get('BillingStreet'))) {
            account.BillingStreet = (String) accountData.get('BillingStreet').trim();
        }
        if (accountData.containsKey('ShippingCity') && isNotNullOrEmpty((String) accountData.get('ShippingCity'))) {
            account.ShippingCity = (String) accountData.get('ShippingCity').trim();
            account.BillingCity = (String) accountData.get('ShippingCity').trim();
        }
        if (accountData.containsKey('BillingCity') && isNotNullOrEmpty((String) accountData.get('BillingCity'))) {
            account.BillingCity = (String) accountData.get('BillingCity').trim();
        }
        if (
            accountData.containsKey('ShippingStateCode') &&
            isNotNullOrEmpty((String) accountData.get('ShippingStateCode'))
        ) {
            account.ShippingStateCode = (String) accountData.get('ShippingStateCode').trim();
            account.BillingStateCode = (String) accountData.get('ShippingStateCode').trim();
        }
        if (
            accountData.containsKey('BillingStateCode') &&
            isNotNullOrEmpty((String) accountData.get('BillingStateCode'))
        ) {
            account.BillingStateCode = (String) accountData.get('BillingStateCode').trim();
        }
        if (
            accountData.containsKey('ShippingPostalCode') &&
            isNotNullOrEmpty((String) accountData.get('ShippingPostalCode'))
        ) {
            account.ShippingPostalCode = (String) accountData.get('ShippingPostalCode').trim();
            account.BillingPostalCode = (String) accountData.get('ShippingPostalCode').trim();
        }
        if (
            accountData.containsKey('BillingPostalCode') &&
            isNotNullOrEmpty((String) accountData.get('BillingPostalCode'))
        ) {
            account.BillingPostalCode = (String) accountData.get('BillingPostalCode').trim();
        }
        if (
            accountData.containsKey('Mailing_County__c') &&
            isNotNullOrEmpty((String) accountData.get('Mailing_County__c'))
        ) {
            account.Mailing_County__c = (String) accountData.get('Mailing_County__c').trim();
        }
        if (
            accountData.containsKey('VRNA__Referral_Source__c') &&
            isNotNullOrEmpty((String) accountData.get('VRNA__Referral_Source__c'))
        ) {
            account.VRNA__Referral_Source__c = (String) accountData.get('VRNA__Referral_Source__c').trim();
        }
        if (accountData.containsKey('Partner__c') && isNotNullOrEmpty((String) accountData.get('Partner__c'))) {
            account.Partner__c = (Id) accountData.get('Partner__c').trim();
        }
        if (
            accountData.containsKey('Customer_Name__c') &&
            isNotNullOrEmpty((String) accountData.get('Customer_Name__c'))
        ) {
            account.Customer_Name__c = (Id) accountData.get('Customer_Name__c').trim();
        }
        if (
            accountData.containsKey('Creation_Source__c') &&
            isNotNullOrEmpty((String) accountData.get('Creation_Source__c'))
        ) {
            account.Creation_Source__c = (String) accountData.get('Creation_Source__c').trim();
        }

        insert account;
        return account;
    }
    private static VRNA__Policy__c createPolicy(Map<String, String> accountData, Id accountId) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        if (accountId != null) {
            List<Account> accounts = RI_AccountSelector.getAccountsByAccountIds(new List<Id>{ accountId });

            if (accounts.isEmpty()) {
                return policy;
            }

            Account account = accounts[0];

            policy.VRNA__Account__c = accountId;
            if (
                (accountData.containsKey('Lob') && isNotNullOrEmpty((String) accountData.get('Lob'))) ||
                (accountData.containsKey('AccountId') && isNotNullOrEmpty((String) accountData.get('AccountId')))
            ) {
                policy.RecordTypeId = (Id) getPolicyRecordTypeId((String) accountData.get('Lob'), accountId);
                policy.VRNA__Department__c = getDepartmentForLobOrAccount(
                    accountData.containsKey('Lob') && accountData.get('Lob') != null
                        ? (String) accountData.get('Lob').trim()
                        : '',
                    accountId
                );
            }
            String creationSource = accountData.containsKey('Creation_Source__c')
                ? (String) accountData.get('Creation_Source__c')
                : null;
            policy.VRNA__Status__c = isNotNullOrEmpty(creationSource) &&
                'Cross-sell'.equalsIgnoreCase(creationSource.trim())
                ? 'Quoting'
                : 'Pre-Qualification';
            if (
                accountData.containsKey('VRNA__Effective_Date__c') &&
                isNotNullOrEmpty((String) accountData.get('VRNA__Effective_Date__c'))
            ) {
                policy.VRNA__Effective_Date__c = Date.valueOf(
                    (String) accountData.get('VRNA__Effective_Date__c').trim()
                );
            }
            if (
                accountData.containsKey('VRNA__Target_Premium__c') &&
                isNotNullOrEmpty((String) accountData.get('VRNA__Target_Premium__c'))
            ) {
                policy.VRNA__Target_Premium__c = Decimal.valueOf(
                    (String) accountData.get('VRNA__Target_Premium__c').trim()
                );
            }
            if (
                accountData.containsKey('VRNA__Account_Manager__c') &&
                isNotNullOrEmpty((String) accountData.get('VRNA__Account_Manager__c'))
            ) {
                policy.VRNA__Account_Manager__c = (Id) accountData.get('VRNA__Account_Manager__c').trim();
            } else {
                policy.VRNA__Account_Manager__c = account.VRNA__Account_Manager__c;
            }
            if (
                accountData.containsKey('VRNA__Policy_Type__c') &&
                isNotNullOrEmpty((String) accountData.get('VRNA__Policy_Type__c'))
            ) {
                policy.VRNA__Policy_Type__c = (String) accountData.get('VRNA__Policy_Type__c').trim();
            }
            if (
                accountData.containsKey('Creation_Source__c') &&
                isNotNullOrEmpty((String) accountData.get('Creation_Source__c'))
            ) {
                policy.Creation_Source__c = (String) accountData.get('Creation_Source__c').trim();
            }
            policy.VRNA__Primary_Producer__c = UserInfo.getUserId();

            if (account.Customer_Service_Rep__c != null) {
                policy.Customer_Service_Representative__c = account.Customer_Service_Rep__c;
            }

            if (account.ShippingStateCode != null) {
                policy.VRNA__Policy_Issuing_State_picklist__c = account.ShippingStateCode;
            }

            insert policy;
        }
        return policy;
    }
    private static Boolean isNotNullOrEmpty(String value) {
        return value != null && !String.isEmpty(value) && value != '';
    }
    @AuraEnabled
    public static string createQuote(Map<String, String> quoteData) {
        try {
            Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c();

            if (quoteData.containsKey('Status__c') && isNotNullOrEmpty((String) quoteData.get('Status__c'))) {
                proposedCarrier.Status__c = (String) quoteData.get('Status__c');
            }
            if (
                quoteData.containsKey('Carrier_Name__c') && isNotNullOrEmpty((String) quoteData.get('Carrier_Name__c'))
            ) {
                proposedCarrier.Carrier_Name__c = (Id) quoteData.get('Carrier_Name__c').trim();
            } else {
                return null;
            }
            if (
                quoteData.containsKey('Billing_Company__c') &&
                isNotNullOrEmpty((String) quoteData.get('Billing_Company__c'))
            ) {
                proposedCarrier.Billing_Company__c = (Id) quoteData.get('Billing_Company__c').trim();
            }
            if (quoteData.containsKey('Policy__c') && isNotNullOrEmpty((String) quoteData.get('Policy__c'))) {
                proposedCarrier.Policy__c = (Id) quoteData.get('Policy__c').trim();
            } else {
                return null;
            }
            if (quoteData.containsKey('Premium__c') && isNotNullOrEmpty((String) quoteData.get('Premium__c'))) {
                proposedCarrier.Premium__c = Decimal.valueOf((String) quoteData.get('Premium__c').trim());
            }
            if (quoteData.containsKey('Policy_Term__c') && isNotNullOrEmpty((String) quoteData.get('Policy_Term__c'))) {
                proposedCarrier.Policy_Term__c = (String) quoteData.get('Policy_Term__c').trim();
            }
            if (quoteData.containsKey('Comments__c') && isNotNullOrEmpty((String) quoteData.get('Comments__c'))) {
                proposedCarrier.Comments__c = (String) quoteData.get('Comments__c').trim();
            }
            if (quoteData.containsKey('Comments__c') && isNotNullOrEmpty((String) quoteData.get('Comments__c'))) {
                proposedCarrier.Comments__c = (String) quoteData.get('Comments__c').trim();
            }
            if (
                quoteData.containsKey('Competitive_Quote_Flag__c') &&
                isNotNullOrEmpty((String) quoteData.get('Competitive_Quote_Flag__c'))
            ) {
                proposedCarrier.Competitive_Quote_Flag__c = Boolean.valueOf(
                    (String) quoteData.get('Competitive_Quote_Flag__c').trim()
                );
            }
            if (quoteData.containsKey('Source__c') && isNotNullOrEmpty((String) quoteData.get('Source__c'))) {
                proposedCarrier.Source__c = (String) quoteData.get('Source__c');
            }
            insert proposedCarrier;
            return proposedCarrier.Id;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
    @AuraEnabled
    public static void createOrUpdateCoverages(List<Map<String, String>> coverages, Id quoteId, String action) {
        List<Proposed_Coverage__c> proposedCoverages = new List<Proposed_Coverage__c>();
        for (Map<String, String> coverage : coverages) {
            Proposed_Coverage__c proposedCoverage = new Proposed_Coverage__c();
            if (
                coverage.containsKey('Coverage_Type__c') && isNotNullOrEmpty((String) coverage.get('Coverage_Type__c'))
            ) {
                proposedCoverage.Coverage_Type__c = (String) coverage.get('Coverage_Type__c');
            }
            if (
                coverage.containsKey('Coverage_Value__c') &&
                isNotNullOrEmpty((String) coverage.get('Coverage_Value__c'))
            ) {
                proposedCoverage.Coverage_Value__c = (String) coverage.get('Coverage_Value__c');
            }
            if (coverage.containsKey('Value_Type__c') && isNotNullOrEmpty((String) coverage.get('Value_Type__c'))) {
                proposedCoverage.Value_Type__c = (String) coverage.get('Value_Type__c');
            }
            if (coverage.containsKey('Option__c') && isNotNullOrEmpty((String) coverage.get('Option__c'))) {
                proposedCoverage.Option__c = (String) coverage.get('Option__c');
            }
            if (coverage.containsKey('Id') && isNotNullOrEmpty((String) coverage.get('Id'))) {
                proposedCoverage.Id = (String) coverage.get('Id');
            }
            if (action != null && action == 'insert') {
                proposedCoverage.Proposed_Carrier__c = quoteId;
            }
            proposedCoverages.add(proposedCoverage);
        }
        if (!proposedCoverages.isEmpty()) {
            if (action != null && action == 'insert') {
                insert proposedCoverages;
            } else if (action != null && action == 'update') {
                update proposedCoverages;
            } else {
                return;
            }
        }
    }
    @AuraEnabled(cacheable=true)
    public static Id getPolicyRecordTypeId(String lob, String selectedAccountId) {
        String developerName;
        if (selectedAccountId != null && selectedAccountId != '') {
            lob = getDepartmentForLobOrAccount(lob, selectedAccountId);
        }
        if (lob == 'Personal') {
            developerName = 'Prospective_PL';
        } else {
            developerName = 'Prospective_P_C';
        }
        RecordType rt = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'VRNA__Policy__c' AND DeveloperName = :developerName
            LIMIT 1
        ];
        return rt != null ? rt.Id : null;
    }

    @AuraEnabled(cacheable=true)
    public static String getDepartmentForLobOrAccount(String lob, String selectedAccountId) {
        if (selectedAccountId != null) {
            Account account = [SELECT Id, Record_Type_Initial__c FROM Account WHERE Id = :selectedAccountId LIMIT 1];
            if (account != null) {
                if (account.Record_Type_Initial__c == 'Individual') {
                    return 'Personal';
                } else if (account.Record_Type_Initial__c == 'Business') {
                    return 'Commercial';
                }
            }
        }
        return lob;
    }
    @AuraEnabled(cacheable=true)
    public static Id getAccountRecordTypeIdForLOB(String lob) {
        String developerName;
        if (lob == 'Personal') {
            developerName = 'Individual_Account_Suspect_Prospect';
        } else {
            developerName = 'Business_Account_Suspect_Prospect';
        }
        RecordType rt = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Account' AND DeveloperName = :developerName
            LIMIT 1
        ];
        return rt != null ? rt.Id : null;
    }
    @AuraEnabled(cacheable=true)
    public static List<Proposed_Carrier__c> getProposals(String policyId) {
        // Check if policyId is not null or empty
        if (String.isEmpty(policyId)) {
            return new List<Proposed_Carrier__c>(); // Return an empty list if policyId is empty
        }
        // Query for Proposed Carriers related to a Policy (adjust as needed)
        List<Proposed_Carrier__c> proposals = [
            SELECT
                Id,
                Name,
                Carrier_Name__r.Name,
                Carrier_Name__r.Carrier_Short_Name__c,
                Billing_Company__r.Name,
                Premium__c,
                Status__c,
                Comments__c,
                Policy_Term__c,
                CreatedDate
            FROM Proposed_Carrier__c
            WHERE Policy__c = :policyId
            ORDER BY CreatedDate DESC
        ]; // Adjust relationship and filters as needed
        return proposals;
    }
    @AuraEnabled
    public static Map<String, List<String>> getSelectedDocIds(List<Map<String, String>> quoteDetails) {
        Map<String, List<String>> docIdsMap = new Map<String, List<String>>();
        for (Map<String, String> quote : quoteDetails) {
            String quoteId = quote.get('Id');
            if (quoteId != null && quoteId != '') {
                List<RI_VDocFileResponse> documentsResponses = RI_DocumentUploadController.getUploadedDocuments(
                    quoteId,
                    null,
                    null
                );
                if (documentsResponses != null && !documentsResponses.isEmpty()) {
                    List<String> docIds = new List<String>();
                    for (RI_VDocFileResponse response : documentsResponses) {
                        docIds.add('{"docId":"' + response.docId + '","fileName":"' + response.fileName + '"}');
                    }
                    docIdsMap.put(quoteId, docIds);
                }
            }
        }
        return docIdsMap;
    }
    @AuraEnabled
    public static void deleteProposal(String proposalId) {
        try {
            // Check if the proposal exists before deleting
            Proposed_Carrier__c proposalToDelete = [
                SELECT Id
                FROM Proposed_Carrier__c
                WHERE Id = :proposalId
                LIMIT 1
            ];

            // Perform the deletion
            delete proposalToDelete;
        } catch (Exception e) {
            // Throw a custom exception that can be handled in the LWC
            throw new AuraHandledException('Error deleting proposal: ' + e.getMessage());
        }
    }
    @AuraEnabled
    public static string updateProposal(Map<String, Object> quoteData) {
        try {
            // Retrieve the existing proposal
            Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c(Id = (Id) quoteData.get('Id'));
            // Update fields if they exist in the input map
            if (
                quoteData.containsKey('Carrier_Name__c') && isNotNullOrEmpty((String) quoteData.get('Carrier_Name__c'))
            ) {
                proposedCarrier.Carrier_Name__c = (Id) quoteData.get('Carrier_Name__c');
            }
            if (
                quoteData.containsKey('Billing_Company__c') &&
                isNotNullOrEmpty((String) quoteData.get('Billing_Company__c'))
            ) {
                proposedCarrier.Billing_Company__c = (Id) quoteData.get('Billing_Company__c');
            }

            if (quoteData.containsKey('Premium__c') && isNotNullOrEmpty((String) quoteData.get('Premium__c'))) {
                proposedCarrier.Premium__c = Decimal.valueOf((String) quoteData.get('Premium__c'));
            }

            if (quoteData.containsKey('Policy_Term__c') && isNotNullOrEmpty((String) quoteData.get('Policy_Term__c'))) {
                proposedCarrier.Policy_Term__c = (String) quoteData.get('Policy_Term__c');
            }

            if (quoteData.containsKey('Comments__c') && isNotNullOrEmpty((String) quoteData.get('Comments__c'))) {
                proposedCarrier.Comments__c = (String) quoteData.get('Comments__c');
            }

            if (quoteData.containsKey('Status__c') && isNotNullOrEmpty((String) quoteData.get('Status__c'))) {
                proposedCarrier.Status__c = (String) quoteData.get('Status__c');
            }

            if (
                quoteData.containsKey('Competitive_Quote_Flag__c') &&
                isNotNullOrEmpty((String) quoteData.get('Competitive_Quote_Flag__c'))
            ) {
                proposedCarrier.Competitive_Quote_Flag__c = Boolean.valueOf(
                    (String) quoteData.get('Competitive_Quote_Flag__c')
                );
            }
            // Perform the update
            update proposedCarrier;
            return proposedCarrier.Id;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /*
     * @name: getCoverages
     * @description: Method to retrieve proposed coverages for a given quote Id
     * @param: String quoteId
     * @return: List<Proposed_Coverage__c>
     */
    @AuraEnabled(cacheable=true)
    public static List<Proposed_Coverage__c> getCoverages(String quoteId) {
        // Check if quoteId is not null or empty
        System.debug('Get coverage requested for quote: ' + quoteId);
        if (String.isEmpty(quoteId)) {
            return new List<Proposed_Coverage__c>(); // Return an empty list if quoteId is empty
        }
        // Query for Proposed Coverages related to a quote
        List<Proposed_Coverage__c> coverages = [
            SELECT Id, Coverage_Type__c, Coverage_Value__c, Option__c, CreatedDate
            FROM Proposed_Coverage__c
            WHERE Proposed_Carrier__c = :quoteId
            ORDER BY CreatedDate DESC
        ]; // Adjust relationship and filters as needed
        System.debug('Proposed coverages retrieved for quote: ' + quoteId);
        return coverages;
    }

    /*
     * @name: deleteCoverage
     * @description: Method to delete a coverage record
     * @param: String coverageId
     * @return: void
     */
    @AuraEnabled
    public static void deleteCoverage(String coverageId) {
        System.debug('Deleting coverage requested with coverageId: ' + coverageId);
        try {
            // Check if the coverage exists before deleting
            Proposed_Coverage__c coverageToDelete = [
                SELECT Id
                FROM Proposed_Coverage__c
                WHERE Id = :coverageId
                LIMIT 1
            ];

            // Perform the deletion
            delete coverageToDelete;
            System.debug('Coverage deleted with coverageId: ' + coverageId);
        } catch (Exception e) {
            System.debug('Error deleting coverage: ' + coverageId + e.getMessage());
            // Throw a custom exception that can be handled in the LWC
            throw new AuraHandledException('Error deleting coverage: ' + e.getMessage());
        }
    }
}

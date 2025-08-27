/**
 * @description Service class for handling data retrieval and processing for document requests.
 * Extracted from RI_Document_Request to reduce cyclomatic complexity and improve maintainability.
 * @author Sumee
 * @date 2025-08-25
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_DocumentRequestDataService {
    /**
     * @description Data wrapper for document request processing
     */
    public class DocumentRequestData {
        public Map<Id, Account> policyIdVsAccount;
        public Map<Id, Id> accountToContactMap;
        public Map<Id, String> documentRequestToEmailMap;
        public Map<Id, String> documentRequestToNameMap;
        public Map<Id, String> documentRequestToContactIdMap;

        /**
         * @description Constructor for DocumentRequestData
         * @param policyIdVsAccount Map of policy ID to account
         * @param accountToContactMap Map of account ID to contact ID
         * @param documentRequestToEmailMap Map of document request ID to email
         * @param documentRequestToNameMap Map of document request ID to name
         * @param documentRequestToContactIdMap Map of document request ID to contact ID
         */
        public DocumentRequestData(
            Map<Id, Account> policyIdVsAccount,
            Map<Id, Id> accountToContactMap,
            Map<Id, String> documentRequestToEmailMap,
            Map<Id, String> documentRequestToNameMap,
            Map<Id, String> documentRequestToContactIdMap
        ) {
            this.policyIdVsAccount = policyIdVsAccount;
            this.accountToContactMap = accountToContactMap;
            this.documentRequestToEmailMap = documentRequestToEmailMap;
            this.documentRequestToNameMap = documentRequestToNameMap;
            this.documentRequestToContactIdMap = documentRequestToContactIdMap;
        }
    }

    /**
     * @description Get all necessary data for document request processing
     * @param updatedDocReqRecords List of document requests to process
     * @return DocumentRequestData Complete data set for processing
     */
    public static DocumentRequestData getDocumentRequestData(List<Document_Request__c> updatedDocReqRecords) {
        Map<Id, Account> policyIdVsAccount = new Map<Id, Account>();
        Map<Id, Id> accountToContactMap = new Map<Id, Id>();
        Map<Id, String> documentRequestToEmailMap = new Map<Id, String>();
        Map<Id, String> documentRequestToNameMap = new Map<Id, String>();
        Map<Id, String> documentRequestToContactIdMap = new Map<Id, String>();

        // Get policy and account information
        List<Id> policyIds = RI_DocumentRequestValidationService.extractPolicyIds(updatedDocReqRecords);
        Map<String, Object> accountData = getAccountData(policyIds);
        policyIdVsAccount = (Map<Id, Account>) accountData.get('policyIdVsAccount');
        accountToContactMap = (Map<Id, Id>) accountData.get('accountToContactMap');

        // Handle underwriting submission requests
        Map<String, Map<Id, String>> underwritingData = getUnderwritingSubmissionData(updatedDocReqRecords);
        documentRequestToEmailMap = underwritingData.get('emailMap');
        documentRequestToNameMap = underwritingData.get('nameMap');
        documentRequestToContactIdMap = underwritingData.get('contactIdMap');

        return new DocumentRequestData(
            policyIdVsAccount,
            accountToContactMap,
            documentRequestToEmailMap,
            documentRequestToNameMap,
            documentRequestToContactIdMap
        );
    }

    /**
     * @description Get account data for document requests
     * @param policyIds List of policy IDs
     * @return Map<String, Object> Map containing policyIdVsAccount and accountToContactMap
     */
    private static Map<String, Object> getAccountData(List<Id> policyIds) {
        Map<Id, Account> policyIdVsAccount = new Map<Id, Account>();
        Map<Id, Id> accountToContactMap = new Map<Id, Id>();

        if (policyIds.isEmpty()) {
            return createEmptyAccountData();
        }

        List<VRNA__Policy__c> associatedPolicies = getAssociatedPolicies(policyIds);
        List<Id> accountIds = extractAccountIds(associatedPolicies);

        if (accountIds.isEmpty()) {
            return createEmptyAccountData();
        }

        List<Account> associatedAccounts = RI_AccountSelector.getAccountsByAccountIds(accountIds);
        Map<Id, Account> accountsMap = new Map<Id, Account>(associatedAccounts);

        List<Contact> contacts = RI_ContactSelector.getContactsByAccountIds(accountIds);
        accountToContactMap = buildAccountToContactMap(associatedAccounts, contacts);

        policyIdVsAccount = buildPolicyToAccountMap(associatedPolicies, accountsMap);

        return new Map<String, Object>{
            'policyIdVsAccount' => policyIdVsAccount,
            'accountToContactMap' => accountToContactMap
        };
    }

    /**
     * @description Create empty account data map
     * @return Map<String, Object> Empty account data structure
     */
    private static Map<String, Object> createEmptyAccountData() {
        return new Map<String, Object>{
            'policyIdVsAccount' => new Map<Id, Account>(),
            'accountToContactMap' => new Map<Id, Id>()
        };
    }

    /**
     * @description Build policy to account mapping
     * @param associatedPolicies List of policies
     * @param accountsMap Map of account ID to account
     * @return Map<Id, Account> Map of policy ID to account
     */
    private static Map<Id, Account> buildPolicyToAccountMap(
        List<VRNA__Policy__c> associatedPolicies,
        Map<Id, Account> accountsMap
    ) {
        Map<Id, Account> policyIdVsAccount = new Map<Id, Account>();

        for (VRNA__Policy__c policy : associatedPolicies) {
            if (accountsMap.containsKey(policy.VRNA__Account__c)) {
                policyIdVsAccount.put(policy.Id, accountsMap.get(policy.VRNA__Account__c));
            }
        }

        return policyIdVsAccount;
    }

    /**
     * @description Extract account IDs from policies
     * @param associatedPolicies List of policies
     * @return List<Id> List of account IDs
     */
    private static List<Id> extractAccountIds(List<VRNA__Policy__c> associatedPolicies) {
        List<Id> accountIds = new List<Id>();
        for (VRNA__Policy__c policy : associatedPolicies) {
            if (String.isNotBlank(policy.VRNA__Account__c)) {
                accountIds.add(policy.VRNA__Account__c);
            }
        }
        return accountIds;
    }

    /**
     * @description Build account to contact mapping
     * @param associatedAccounts List of accounts
     * @param contacts List of contacts
     * @return Map<Id, Id> Map of account ID to contact ID
     */
    private static Map<Id, Id> buildAccountToContactMap(List<Account> associatedAccounts, List<Contact> contacts) {
        Map<Id, Id> accountToContactMap = new Map<Id, Id>();
        Map<Id, Contact> contactsByAccountId = buildContactsByAccountMap(contacts);

        for (Account acc : associatedAccounts) {
            if (String.isNotBlank(acc.VRNA__Email__c) && contactsByAccountId.containsKey(acc.Id)) {
                accountToContactMap.put(acc.Id, contactsByAccountId.get(acc.Id).Id);
            }
        }

        return accountToContactMap;
    }

    /**
     * @description Build contacts by account ID map
     * @param contacts List of contacts
     * @return Map<Id, Contact> Map of account ID to contact
     */
    private static Map<Id, Contact> buildContactsByAccountMap(List<Contact> contacts) {
        Map<Id, Contact> contactsByAccountId = new Map<Id, Contact>();

        for (Contact con : contacts) {
            contactsByAccountId.put(con.AccountId, con);
        }

        return contactsByAccountId;
    }

    /**
     * @description Get underwriting submission data for document requests
     * @param updatedDocReqRecords List of document requests
     * @return Map<String, Map<Id, String>> Map containing email, name, and contact ID mappings
     */
    private static Map<String, Map<Id, String>> getUnderwritingSubmissionData(
        List<Document_Request__c> updatedDocReqRecords
    ) {
        Map<Id, String> documentRequestToEmailMap = new Map<Id, String>();
        Map<Id, String> documentRequestToNameMap = new Map<Id, String>();
        Map<Id, String> documentRequestToContactIdMap = new Map<Id, String>();

        Set<Id> underwritingSubmissionIds = RI_DocumentRequestValidationService.extractUnderwritingSubmissionIds(
            updatedDocReqRecords
        );

        if (!underwritingSubmissionIds.isEmpty()) {
            // Validate CRUD permissions for Underwriting_Submission__c
            if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
                Logger.error('Insufficient permissions to access Underwriting_Submission__c records');
                return new Map<String, Map<Id, String>>{
                    'emailMap' => documentRequestToEmailMap,
                    'nameMap' => documentRequestToNameMap,
                    'contactIdMap' => documentRequestToContactIdMap
                };
            }

            List<Underwriting_Submission__c> submissions = [
                SELECT
                    Id,
                    Email__c,
                    Phone__c,
                    Submitted_By__c,
                    Submitted_By__r.Email,
                    Submitted_By__r.Name,
                    Submitted_By__r.ContactId
                FROM Underwriting_Submission__c
                WHERE Id IN :underwritingSubmissionIds
            ];

            Map<String, Map<Id, String>> submissionData = processUnderwritingSubmissions(
                submissions,
                updatedDocReqRecords
            );
            documentRequestToEmailMap = submissionData.get('emailMap');
            documentRequestToNameMap = submissionData.get('nameMap');
            documentRequestToContactIdMap = submissionData.get('contactIdMap');
        }

        return new Map<String, Map<Id, String>>{
            'emailMap' => documentRequestToEmailMap,
            'nameMap' => documentRequestToNameMap,
            'contactIdMap' => documentRequestToContactIdMap
        };
    }

    /**
     * @description Process underwriting submissions to extract email, name, and contact ID data
     * @param submissions List of underwriting submissions
     * @param updatedDocReqRecords List of document requests
     * @return Map<String, Map<Id, String>> Map containing email, name, and contact ID mappings
     */
    private static Map<String, Map<Id, String>> processUnderwritingSubmissions(
        List<Underwriting_Submission__c> submissions,
        List<Document_Request__c> updatedDocReqRecords
    ) {
        Map<Id, String> documentRequestToEmailMap = new Map<Id, String>();
        Map<Id, String> documentRequestToNameMap = new Map<Id, String>();
        Map<Id, String> documentRequestToContactIdMap = new Map<Id, String>();

        for (Underwriting_Submission__c submission : submissions) {
            Map<String, String> recipientData = getRecipientData(submission);

            // Find document requests for this submission
            for (Document_Request__c docRequest : updatedDocReqRecords) {
                if (docRequest.Underwriting_Submission__c == submission.Id) {
                    documentRequestToEmailMap.put(docRequest.Id, recipientData.get('email'));
                    documentRequestToNameMap.put(docRequest.Id, recipientData.get('name'));
                    documentRequestToContactIdMap.put(docRequest.Id, recipientData.get('contactId'));
                }
            }
        }

        return new Map<String, Map<Id, String>>{
            'emailMap' => documentRequestToEmailMap,
            'nameMap' => documentRequestToNameMap,
            'contactIdMap' => documentRequestToContactIdMap
        };
    }

    /**
     * @description Get recipient data from underwriting submission
     * @param submission The underwriting submission record
     * @return Map<String, String> Map containing email, name, and contact ID
     */
    private static Map<String, String> getRecipientData(Underwriting_Submission__c submission) {
        if (hasSubmittedUserEmail(submission)) {
            return new Map<String, String>{
                'email' => submission.Submitted_By__r.Email,
                'name' => submission.Submitted_By__r.Name,
                'contactId' => submission.Submitted_By__r.ContactId
            };
        }

        if (String.isNotBlank(submission.Email__c)) {
            return new Map<String, String>{
                'email' => submission.Email__c,
                'name' => 'Client Representative',
                'contactId' => null
            };
        }

        return new Map<String, String>{ 'email' => null, 'name' => null, 'contactId' => null };
    }

    /**
     * @description Check if submission has submitted user email
     * @param submission The underwriting submission record
     * @return Boolean True if has submitted user email, false otherwise
     */
    private static Boolean hasSubmittedUserEmail(Underwriting_Submission__c submission) {
        return submission.Submitted_By__c != null && String.isNotBlank(submission.Submitted_By__r.Email);
    }

    /**
     * @description Get policies with account IDs
     * @param policyIds List of policy IDs
     * @return List<VRNA__Policy__c> List of policies with account information
     */
    public static List<VRNA__Policy__c> getAssociatedPolicies(List<Id> policyIds) {
        // Validate CRUD permissions
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            Logger.error('Insufficient permissions to access VRNA__Policy__c records');
            return new List<VRNA__Policy__c>();
        }

        List<VRNA__Policy__c> policies = [
            SELECT Id, VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIds AND VRNA__Account__c != NULL
        ];
        return policies;
    }
}

/**
 * @description       : Wholesale service for handling submissions.
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 03-26-2026
 * @last modified by  : Ranjan Koirala
 **/
public without sharing class RI_WholesaleService {
    /**
     * @description Class to represent the resolution of an account
     */
    private class AccountResolution {
        public Account account;
        public Boolean isExisting;
        /**
         * @description Constructor for AccountResolution
         * @param account The account record
         * @param isExisting Whether the account is already existing
         */
        public AccountResolution(Account account, Boolean isExisting) {
            this.account = account;
            this.isExisting = isExisting;
        }
    }

    /**
     * @description Creates a commercial submission
     * @param commercialDTO The commercial submission DTO
     * @return The result map containing account ID and policy IDs
     * @throws RI_MissingParamException if required fields are missing
     * @throws CalloutException if an error occurs
     */
    public static Map<String, Object> createCommercialSubmission(RI_WholesaleDTO.CommercialDTO commercialDTO) {
        Savepoint sp;
        try {
            sp = Database.setSavepoint();

            Logger.info('Creating commercial submission for legacy account: ' + commercialDTO.insured.insuredId);
            AccountResolution ar = resolveAccountFromCommercial(commercialDTO);
            Account account = ar.account;

            List<Contact> contacts = new List<Contact>();
            if (!ar.isExisting) {
                Logger.info('Mapping and creating contacts from commercial DTO');
                contacts = RI_WholesaleMapper.mapContacts(commercialDTO.insured.contacts);
                insertContactsForAccount(account.Id, contacts);
            }

            Logger.info('Mapping and creating policies from commercial DTO');
            List<VRNA__Policy__c> policies = RI_WholesaleMapper.mapPolicies(
                commercialDTO.policies,
                commercialDTO.insured.operations
            );
            List<VRNA__Policy__c> insertedPolicies = insertPoliciesForAccount(account.Id, policies);
            Logger.info('Policies inserted: ' + insertedPolicies.size());

            Logger.info(
                'Commercial submission created successfully for legacy account: ' + commercialDTO.insured.insuredId
            );

            Logger.info('Submitting policies to underwriters');
            List<Map<String, String>> submissionList = RI_WholesaleSubmission.createSubmissionRecordsForPolicies(
                insertedPolicies,
                account
            );
            Logger.info('Submitted to underwriters: ' + submissionList);

            Map<String, Object> result = new Map<String, Object>();
            result.put('accountId', account.Id);
            result.put('accountName', account.Name);
            result.put('submissions', submissionList);
            return result;
        } catch (RI_MissingParamException e) {
            if (sp != null) {
                Database.rollback(sp);
                Logger.warn('Rolled back commercial submission transaction due to error');
            }
            Logger.error('Error creating commercial submission: ' + e.getMessage());
            throw e; // Re-throw to preserve exception type for proper response code mapping
        } catch (Exception e) {
            if (sp != null) {
                Database.rollback(sp);
                Logger.warn('Rolled back commercial submission transaction due to error');
            }
            Logger.error('Error creating commercial submission: ' + e.getMessage());
            throw new CalloutException('Error creating commercial submission: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Resolves the account from the commercial DTO
     * @param commercialDTO The commercial submission DTO
     * @return The account resolution
     */
    private static AccountResolution resolveAccountFromCommercial(RI_WholesaleDTO.CommercialDTO commercialDTO) {
        String insuredId = (commercialDTO != null &&
            commercialDTO.insured != null)
            ? commercialDTO.insured.insuredId
            : null;

        Account existing = RI_WholesaleSelector.getAccountByInsuredId(insuredId);
        if (existing != null) {
            Logger.info('Found existing account for insuredId=' + insuredId + ' accountId=' + existing.Id);
            return new AccountResolution(existing, true);
        }
        return new AccountResolution(createAccountFromCommercial(commercialDTO), false);
    }

    /**
     * @description Creates the account from the commercial DTO
     * @param commercialDTO The commercial submission DTO
     * @return The account
     */
    private static Account createAccountFromCommercial(RI_WholesaleDTO.CommercialDTO commercialDTO) {
        Logger.info('Mapping and creating account from commercial DTO');
        Account account = RI_WholesaleMapper.mapAccountFromCommercial(commercialDTO);
        account.Creation_Source__c = 'Wholesale';
        account.RecordTypeId = RI_Utils.getRecordTypeIdByDevName('Account', 'Business_Account_Suspect_Prospect');
        Database.insert(account, AccessLevel.USER_MODE);
        Logger.info('Account created: ' + account);
        return account;
    }

    /**
     * @description Inserts the contacts for the account
     * @param accountId The account ID
     * @param contacts The contacts to insert
     */
    private static void insertContactsForAccount(Id accountId, List<Contact> contacts) {
        Logger.info('Inserting contacts');
        if (contacts == null || contacts.isEmpty()) {
            return;
        }

        for (Contact c : contacts) {
            c.AccountId = accountId;
        }
        List<Database.SaveResult> contactResults = Database.insert(contacts, false);
        RI_WholesaleSubmission.logSaveResultsOrThrow('Contact', contactResults);
    }

    /**
     * @description Inserts the policies for the account
     * @param accountId The account ID
     * @param policies The policies to insert
     * @return The list of policy IDs
     */
    private static List<VRNA__Policy__c> insertPoliciesForAccount(Id accountId, List<VRNA__Policy__c> policies) {
        Logger.info('Inserting policies');
        if (policies == null || policies.isEmpty()) {
            return new List<VRNA__Policy__c>();
        }

        for (VRNA__Policy__c p : policies) {
            p.VRNA__Account__c = accountId;
            p.VRNA__Status__c = 'Submission to Underwriters';
            // TODO : Primary Produced should be set to the user handling the wholesale submission. For now, setting it to the current user (Renegade System). Later should be set to Ajay Sharma.
            p.VRNA__Primary_Producer__c = UserInfo.getUserId();
            p.Creation_Source__c = 'Wholesale';
        }
        List<Database.SaveResult> policyResults = Database.insert(policies, false);
        RI_WholesaleSubmission.logSaveResultsOrThrow('Policy', policyResults);
        return policies;
    }
}

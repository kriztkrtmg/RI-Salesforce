/**
 * @description       : Wholesale service for handling submissions.
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 12-17-2025
 * @last modified by  : Sankalpa KC
 **/
public with sharing class RI_WholesaleService {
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
            List<VRNA__Policy__c> policies = RI_WholesaleMapper.mapPolicies(commercialDTO.policies);
            List<Id> policyIds = insertPoliciesForAccount(account.Id, policies);

            Logger.info(
                'Commercial submission created successfully for legacy account: ' + commercialDTO.insured.insuredId
            );

            Map<String, Object> result = new Map<String, Object>();
            result.put('accountId', account.Id);
            result.put('policyIds', policyIds);
            return result;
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

        Account existing = findAccountByInsuredId(insuredId);
        if (existing != null) {
            Logger.info('Found existing account for insuredId=' + insuredId + ' accountId=' + existing.Id);
            return new AccountResolution(existing, true);
        }
        return new AccountResolution(createAccountFromCommercial(commercialDTO), false);
    }

    /**
     * @description Finds the account by the insured ID
     * @param insuredId The insured ID
     * @return The account
     */
    private static Account findAccountByInsuredId(String insuredId) {
        if (String.isBlank(insuredId)) {
            return null;
        }

        List<Account> accounts = [
            SELECT Id, Legacy_AccountId__c
            FROM Account
            WHERE Legacy_AccountId__c = :insuredId
            WITH USER_MODE
            LIMIT 1
        ];
        return accounts.isEmpty() ? null : accounts[0];
    }

    /**
     * @description Creates the account from the commercial DTO
     * @param commercialDTO The commercial submission DTO
     * @return The account
     */
    private static Account createAccountFromCommercial(RI_WholesaleDTO.CommercialDTO commercialDTO) {
        Logger.info('Mapping and creating account from commercial DTO');
        Account account = RI_WholesaleMapper.mapAccountFromCommercial(commercialDTO);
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
        List<Database.SaveResult> contactResults = Database.insert(contacts, false, AccessLevel.USER_MODE);
        logSaveResultsOrThrow('Contact', contactResults);
    }

    /**
     * @description Inserts the policies for the account
     * @param accountId The account ID
     * @param policies The policies to insert
     * @return The list of policy IDs
     */
    private static List<Id> insertPoliciesForAccount(Id accountId, List<VRNA__Policy__c> policies) {
        Logger.info('Inserting policies');
        if (policies == null || policies.isEmpty()) {
            return new List<Id>();
        }

        for (VRNA__Policy__c p : policies) {
            p.VRNA__Account__c = accountId;
            p.VRNA__Status__c = 'Submission to Underwriters';
            p.VRNA__Primary_Producer__c = UserInfo.getUserId();
        }
        List<Database.SaveResult> policyResults = Database.insert(policies, false, AccessLevel.USER_MODE);
        logSaveResultsOrThrow('Policy', policyResults);
        return collectIds(policyResults);
    }

    /**
     * @description Collects the IDs from the save results
     * @param results The save results
     * @return The list of IDs
     */
    private static List<Id> collectIds(List<Database.SaveResult> results) {
        List<Id> ids = new List<Id>();
        if (results == null) {
            return ids;
        }
        for (Database.SaveResult sr : results) {
            if (sr != null && sr.isSuccess()) {
                ids.add(sr.getId());
            }
        }
        return ids;
    }

    /**
     * @description Logs the save results or throws an exception
     * @param recordLabel The label of the record
     * @param results The save results
     */
    private static void logSaveResultsOrThrow(String recordLabel, List<Database.SaveResult> results) {
        if (results == null) {
            return;
        }

        for (Integer i = 0; i < results.size(); i++) {
            Database.SaveResult sr = results[i];
            if (sr.isSuccess()) {
                Logger.info(recordLabel + ' inserted idx=' + i + ' id=' + sr.getId());
                continue;
            }

            String msg = (sr.getErrors() != null && !sr.getErrors().isEmpty())
                ? sr.getErrors()[0].getMessage()
                : 'Unknown error';
            Logger.error(recordLabel + ' insert failed idx=' + i + ' msg=' + msg);
            throw new CalloutException(recordLabel + ' insert failed: ' + msg);
        }
    }
}

/**
 * @description
 * Helper class for account related operations
 */
public with sharing class RI_AccountHelper {
    /**
     * @description
     * Get the account by the inbound lead form id
     * @param inboundLeadFormId - The ID of the inbound lead form
     * @return Account - The account
     */
    @AuraEnabled(cacheable=true)
    public static Account getAccountByInboundLeadFormId(Id inboundLeadFormId) {
        /**
         * @description
         * Get the account by the inbound lead form id
         */
        List<Account> accounts = RI_AccountSelector.getAccountsByInboundLeadFormIds(new List<Id>{ inboundLeadFormId });
        if (accounts.size() == 0) {
            throw new AccountHelperException('No Accounts Found');
        }
        return accounts[0];
    }

    /**
     * @description
     * Get the account by the account id
     * @param accountId - The ID of the account
     * @return Account - The account
     */
    public static Account getAccountByAccountId(Id accountId) {
        /**
         * @description
         * Get the account by the account id
         */
        List<Account> accounts = RI_AccountSelector.getAccountsByAccountIds(new List<Id>{ accountId });
        if (accounts.size() == 0) {
            throw new AccountHelperException('No Accounts Found');
        }
        return accounts[0];
    }

    /**
     * @description
     * Get the account by the policy id
     * @param policyId - The ID of the policy
     * @return Account - The account
     */
    @AuraEnabled(cacheable=true)
    public static Account getAccountByPolicyId(Id policyId) {
        List<Account> accounts = RI_AccountSelector.getAccountByPolicyId(policyId);
        if (accounts.size() == 0) {
            throw new AccountHelperException('No Accounts Found');
        }
        return accounts[0];
    }

    /**
     * @description
     * Exception class for account helper
     */
    public class AccountHelperException extends Exception {
    }
}

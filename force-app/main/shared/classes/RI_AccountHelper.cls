public with sharing class RI_AccountHelper {
    public static Account getAccountByInboundLeadFormId(Id inboundLeadFormId) {
        List<Account> accounts = RI_AccountSelector.getAccountsByInboundLeadFormIds(new List<Id>{ inboundLeadFormId });
        if (accounts.size() == 0) {
            throw new AccountHelperException('No Accounts Found');
        }
        return accounts[0];
    }

    public static Account getAccountByAccountId(Id accountId) {
        List<Account> accounts = RI_AccountSelector.getAccountsByAccountIds(new List<Id>{ accountId });
        if (accounts.size() == 0) {
            throw new AccountHelperException('No Accounts Found');
        }
        return accounts[0];
    }

    /**
     * Get the account by the policy id
     */
    public static Account getAccountByPolicyId(Id policyId) {
        List<Account> accounts = RI_AccountSelector.getAccountByPolicyId(policyId);
        if (accounts.size() == 0) {
            throw new AccountHelperException('No Accounts Found');
        }
        return accounts[0];
    }

    public class AccountHelperException extends Exception {
    }
}

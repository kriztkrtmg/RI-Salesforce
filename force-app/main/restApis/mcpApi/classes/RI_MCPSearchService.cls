/**
 * @description Service class providing search operations for MCP API consumers.
 */
public with sharing class RI_MCPSearchService {
    /** @description Wrapper that holds the search type and matching accounts/policies. */
    public class SearchResult {
        public String searchType;
        public List<Account> accounts;
        public RI_PolicyDetailsResponse policyResults;
    }

    /** @description Searches accounts and policies by phone number. */
    public static SearchResult searchByPhone(String phone) {
        SearchResult result = new SearchResult();
        result.searchType = 'phone';
        result.accounts = new List<Account>();
        result.policyResults = RI_PolicySelector.getPoliciesByPhoneNumber(phone);

        if (result.policyResults != null && result.policyResults.policies != null) {
            Set<Id> accountIds = new Set<Id>();
            for (VRNA__Policy__c policy : result.policyResults.policies) {
                if (policy.VRNA__Account__c != null) {
                    accountIds.add(policy.VRNA__Account__c);
                }
            }
            if (!accountIds.isEmpty()) {
                result.accounts = RI_AccountSelector.getAccountsByAccountIds(new List<Id>(accountIds));
            }
        }
        return result;
    }

    /** @description Searches accounts by email address. */
    public static SearchResult searchByEmail(String email) {
        SearchResult result = new SearchResult();
        result.searchType = 'email';
        result.accounts = RI_AccountSelector.getAccountByEmailAddress(new List<String>{ email });
        return result;
    }

    /** @description Searches policies by last name, first name, and zip code. */
    public static SearchResult searchByNameAndZip(String lastName, String firstName, String zipCode) {
        SearchResult result = new SearchResult();
        result.searchType = 'name_zip';
        result.policyResults = RI_PolicySelector.getPoliciesByNameAndZip(lastName, firstName, zipCode);

        if (result.policyResults != null && result.policyResults.policies != null) {
            Set<Id> accountIds = new Set<Id>();
            for (VRNA__Policy__c policy : result.policyResults.policies) {
                if (policy.VRNA__Account__c != null) {
                    accountIds.add(policy.VRNA__Account__c);
                }
            }
            if (!accountIds.isEmpty()) {
                result.accounts = RI_AccountSelector.getAccountsByAccountIds(new List<Id>(accountIds));
            }
        }
        return result;
    }

    /** @description Searches policies by policy number. */
    public static SearchResult searchByPolicyNumber(String policyNumber) {
        SearchResult result = new SearchResult();
        result.searchType = 'policy_number';
        result.policyResults = RI_PolicySelector.getPoliciesByPolicyNumber(policyNumber);

        if (result.policyResults != null && result.policyResults.policies != null) {
            Set<Id> accountIds = new Set<Id>();
            for (VRNA__Policy__c policy : result.policyResults.policies) {
                if (policy.VRNA__Account__c != null) {
                    accountIds.add(policy.VRNA__Account__c);
                }
            }
            if (!accountIds.isEmpty()) {
                result.accounts = RI_AccountSelector.getAccountsByAccountIds(new List<Id>(accountIds));
            }
        }
        return result;
    }

    /** @description Searches policies by vehicle VIN number. */
    public static SearchResult searchByVIN(String vin) {
        SearchResult result = new SearchResult();
        result.searchType = 'vin';
        result.policyResults = RI_PolicySelector.getPoliciesByVINNumber(vin);

        if (result.policyResults != null && result.policyResults.policies != null) {
            Set<Id> accountIds = new Set<Id>();
            for (VRNA__Policy__c policy : result.policyResults.policies) {
                if (policy.VRNA__Account__c != null) {
                    accountIds.add(policy.VRNA__Account__c);
                }
            }
            if (!accountIds.isEmpty()) {
                result.accounts = RI_AccountSelector.getAccountsByAccountIds(new List<Id>(accountIds));
            }
        }
        return result;
    }
}

public with sharing class RI_CrossSellService {
    private static final Set<String> ACTIVE_STATUSES = new Set<String>{ 'Active', 'New', 'Issued', 'In Force' };

    private static final Map<String, Integer> PRIORITY_ORDER = new Map<String, Integer>{
        'CRITICAL' => 0,
        'HIGH' => 1,
        'MEDIUM' => 2,
        'LOW' => 3
    };

    public static List<RI_CrossSellDTO.Recommendation> getRecommendations(Id accountId) {
        List<Account> accounts = RI_AccountSelector.getAccountsByAccountIds(new List<Id>{ accountId });
        if (accounts.isEmpty()) {
            AuraHandledException ex = new AuraHandledException('Account not found: ' + accountId);
            ex.setMessage('Account not found: ' + accountId);
            throw ex;
        }
        Account acc = accounts[0];

        List<String> existingPolicyTypes = getExistingPolicyTypes(accountId);

        RI_CrossSellDTO.RecommendationRequest request = buildRequest(acc, existingPolicyTypes);
        RI_CrossSellDTO.RecommendationResponse response = RI_CrossSellApiClient.getRecommendations(request);

        if (response == null || response.recommendations == null) {
            return new List<RI_CrossSellDTO.Recommendation>();
        }

        return sortByPriority(response.recommendations);
    }

    @TestVisible
    private static List<String> getExistingPolicyTypes(Id accountId) {
        List<VRNA__Policy__c> policies = RI_PolicySelector.getPoliciesByAccountId(accountId);
        Set<String> policyTypes = new Set<String>();

        for (VRNA__Policy__c policy : policies) {
            if (ACTIVE_STATUSES.contains(policy.VRNA__Status__c) && policy.VRNA__Policy_Type__c != null) {
                policyTypes.add(policy.VRNA__Policy_Type__c);
            }
        }

        return new List<String>(policyTypes);
    }

    @TestVisible
    private static RI_CrossSellDTO.RecommendationRequest buildRequest(Account acc, List<String> existingPolicyTypes) {
        RI_CrossSellDTO.RecommendationRequest request = new RI_CrossSellDTO.RecommendationRequest();
        request.account_id = acc.Id;
        request.existing_policies = existingPolicyTypes;

        RI_CrossSellDTO.Demographics demographics = new RI_CrossSellDTO.Demographics();
        demographics.state = String.isNotBlank(acc.BillingState) ? acc.BillingState : acc.ShippingState;
        demographics.zip = String.isNotBlank(acc.BillingPostalCode) ? acc.BillingPostalCode : acc.ShippingPostalCode;
        request.demographics = demographics;

        return request;
    }

    @TestVisible
    private static List<RI_CrossSellDTO.Recommendation> sortByPriority(
        List<RI_CrossSellDTO.Recommendation> recommendations
    ) {
        List<PrioritySortWrapper> wrappers = new List<PrioritySortWrapper>();
        for (RI_CrossSellDTO.Recommendation rec : recommendations) {
            wrappers.add(new PrioritySortWrapper(rec));
        }
        wrappers.sort();

        List<RI_CrossSellDTO.Recommendation> sorted = new List<RI_CrossSellDTO.Recommendation>();
        for (PrioritySortWrapper wrapper : wrappers) {
            sorted.add(wrapper.recommendation);
        }
        return sorted;
    }

    private class PrioritySortWrapper implements Comparable {
        public RI_CrossSellDTO.Recommendation recommendation;

        public PrioritySortWrapper(RI_CrossSellDTO.Recommendation rec) {
            this.recommendation = rec;
        }

        public Integer compareTo(Object other) {
            PrioritySortWrapper otherWrapper = (PrioritySortWrapper) other;
            Integer thisOrder = PRIORITY_ORDER.containsKey(this.recommendation.priority?.toUpperCase())
                ? PRIORITY_ORDER.get(this.recommendation.priority.toUpperCase())
                : 99;
            Integer otherOrder = PRIORITY_ORDER.containsKey(otherWrapper.recommendation.priority?.toUpperCase())
                ? PRIORITY_ORDER.get(otherWrapper.recommendation.priority.toUpperCase())
                : 99;
            return thisOrder - otherOrder;
        }
    }
}

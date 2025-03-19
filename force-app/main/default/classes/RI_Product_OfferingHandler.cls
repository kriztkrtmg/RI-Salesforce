public with sharing class RI_Product_OfferingHandler {
    private static final String CROSS_SELL_SOURCE = 'Identified Offering';
    private static final String STATUS_PRE_QUALIFICATION = 'Pre-Qualification';
    
    public static final Id POLICY_PROSPECTIVE_PL = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_PL')
        .getRecordTypeId();
    
    public static final Id POLICY_PROSPECTIVE_CL = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_P_C')
        .getRecordTypeId();
    
    public static void execute(List<Product_Offering__c> newList) {
        if (Trigger.isInsert) {
            if (Trigger.isBefore) {
                prepareDataForInsert(newList);
            }
            if (Trigger.isAfter) {
                RI_ProductOffering_TaskHandler.createTasksForProductOfferings(newList);
            }
        }
    }
    
    public static void prepareDataForInsert(List<Product_Offering__c> newRecords) {
        if (newRecords == null || newRecords.isEmpty()) {
            return;
        }
        
        Map<Id, VRNA__Policy__c> productToPolicyMap = createPolicyFromAccount(newRecords);
        if(!productToPolicyMap.isEmpty()){
            for (Product_Offering__c product : newRecords) {
                if (productToPolicyMap.containsKey(product.Id)) {
                    product.Cross_Sell_Policy__c = productToPolicyMap.get(product.Id).Id;
                }
            }
        }
    }
    
    private static Map<Id, VRNA__Policy__c> createPolicyFromAccount(List<Product_Offering__c> records) {
        Map<Id, VRNA__Policy__c> productToPolicyMap = new Map<Id, VRNA__Policy__c>();
        
        // Get account and policy IDs
        Map<String, Set<Id>> ids = getAccountAndPolicyIdsFromProductOfferings(records);
        Set<Id> accountIds = ids.get('accountIds');
        Set<Id> policyIds = ids.get('policyIds');
        
        if (accountIds.isEmpty() && policyIds.isEmpty()) {
            return productToPolicyMap;
        }
        
        Map<Id, Account> accountMap = queryAccounts(accountIds);
        Map<Id, VRNA__Policy__c> policyMap = queryPolicies(policyIds);
        
        for (Product_Offering__c product : records) {
            if (product.Master_Account__c != null && product.Opportunity_Source__c == 'Account' && accountMap.containsKey(product.Master_Account__c)) {
                VRNA__Policy__c newPolicy = createPolicy(accountMap.get(product.Master_Account__c), product);
                productToPolicyMap.put(product.Id, newPolicy);
            }
            if (product.Master_Policy__c != null && product.Opportunity_Source__c == 'Policy' && policyMap.containsKey(product.Master_Policy__c)) {
                VRNA__Policy__c newPolicy = createPolicyFromPolicy(policyMap.get(product.Master_Policy__c), product);
                productToPolicyMap.put(product.Id, newPolicy);
            }
        }
        
        insertPolicies(productToPolicyMap.values());
        return productToPolicyMap;
    }
    
    private static Map<String, Set<Id>> getAccountAndPolicyIdsFromProductOfferings(List<Product_Offering__c> records) {
        Set<Id> accountIds = new Set<Id>();
        Set<Id> policyIds = new Set<Id>();
        
        for (Product_Offering__c product : records) {
            if (product.Opportunity_Source__c == 'Account' && product.Master_Account__c != null) {
                accountIds.add(product.Master_Account__c);
            }
            if (product.Opportunity_Source__c == 'Policy' && product.Master_Policy__c != null) {
                policyIds.add(product.Master_Policy__c);
            }
        }
        
        // Return both sets in a map
        Map<String, Set<Id>> resultMap = new Map<String, Set<Id>>();
        resultMap.put('accountIds', accountIds);
        resultMap.put('policyIds', policyIds);
        
        return resultMap;
    }
    
    private static Map<Id, Account> queryAccounts(Set<Id> accountIds) {
        return new Map<Id, Account>([
            SELECT Id, Name, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, 
            Agency__c, Branch__c, VRNA__House_Account__c, 
            VRNA__Account_Department__c, RecordType.DeveloperName, ShippingStateCode
            FROM Account 
            WHERE Id IN :accountIds
        ]);
    }
    
    private static Map<Id, VRNA__Policy__c> queryPolicies(Set<Id> policyIds) {
        return new Map<Id, VRNA__Policy__c>([
            SELECT Id, Name,VRNA__Account__r.RecordType.DeveloperName, 
			 VRNA__House__c,VRNA__Account_Manager__c, VRNA__Agency__c,
            VRNA__Primary_Producer__c,VRNA__Branch__c,
            VRNA__Policy_Issuing_State_picklist__c
            FROM VRNA__Policy__c 
            WHERE Id IN :policyIds
        ]);
    }
    
    private static VRNA__Policy__c createPolicy(Account relatedAccount, Product_Offering__c product) {
        VRNA__Policy__c newPolicy = new VRNA__Policy__c();
        
        setPolicyRecordTypeAndDepartment(newPolicy, relatedAccount);
        setCommonPolicyFields(newPolicy, product);
        
        newPolicy.VRNA__Account__c = relatedAccount.Id;
        newPolicy.VRNA__House__c = relatedAccount.VRNA__House_Account__c;
        newPolicy.VRNA__Primary_Producer__c = relatedAccount.VRNA__Primary_Producer__c;
        newPolicy.VRNA__Account_Manager__c = relatedAccount.VRNA__Account_Manager__c;
        newPolicy.VRNA__Branch__c = relatedAccount.Branch__c;
        newPolicy.VRNA__Agency__c = relatedAccount.Agency__c;
        newPolicy.VRNA__Policy_Issuing_State_picklist__c = relatedAccount.ShippingStateCode;
        
        return newPolicy;
    }
    
    private static VRNA__Policy__c createPolicyFromPolicy(VRNA__Policy__c relatedPolicy, Product_Offering__c product) {
        VRNA__Policy__c newPolicy = new VRNA__Policy__c();
        
        setPolicyRecordTypeAndDepartment(newPolicy, relatedPolicy.VRNA__Account__r);
        setCommonPolicyFields(newPolicy, product);
        
        newPolicy.VRNA__Account__c = relatedPolicy.VRNA__Account__c;
        newPolicy.VRNA__House__c = relatedPolicy.VRNA__House__c;
        newPolicy.VRNA__Primary_Producer__c = relatedPolicy.VRNA__Primary_Producer__c;
        newPolicy.VRNA__Account_Manager__c = relatedPolicy.VRNA__Account_Manager__c;
        newPolicy.VRNA__Branch__c = relatedPolicy.VRNA__Branch__c;
        newPolicy.VRNA__Agency__c = relatedPolicy.VRNA__Agency__c;
        newPolicy.VRNA__Policy_Issuing_State_picklist__c = relatedPolicy.VRNA__Policy_Issuing_State_picklist__c ;
        
        return newPolicy;
    }
    
    private static void setPolicyRecordTypeAndDepartment(VRNA__Policy__c policy, Account relatedAccount) {
        if (relatedAccount.RecordType.DeveloperName != null) {
            if (relatedAccount.RecordType.DeveloperName.startsWith('Individual_Account_')) {
                policy.RecordTypeId = POLICY_PROSPECTIVE_PL;
                policy.VRNA__Department__c = 'Personal';
            } 
            if (relatedAccount.RecordType.DeveloperName.startsWith('Business_Account_')) {
                policy.RecordTypeId = POLICY_PROSPECTIVE_CL;
                policy.VRNA__Department__c = 'Commercial';
            }
        }
    }
    
    private static void setCommonPolicyFields(VRNA__Policy__c policy, Product_Offering__c product) {
        policy.VRNA__Policy_Type__c = product.Policy_Type__c;
        policy.Cross_Sell__c = true;
        policy.VRNA__Status__c = STATUS_PRE_QUALIFICATION;
        policy.Cross_Sell_Source__c = CROSS_SELL_SOURCE;
    }
    
    private static void insertPolicies(List<VRNA__Policy__c> policies) {
        if (!policies.isEmpty()) {
            List<Database.SaveResult> results = Database.insert(policies, false);
            logSaveResults(results);
        }
    }
    
    private static void logSaveResults(List<Database.SaveResult> results) {
        List<String> errorMessages = new List<String>();
        
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                errorMessages.add('Failed to save record. Errors: ' + result.getErrors());
            }
        }
        
        if (!errorMessages.isEmpty()) {
            Logger.error(String.join(errorMessages, '\n'));
            Logger.saveLog();
        }
    }
}
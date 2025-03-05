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
        if (Trigger.isBefore) {
            if (Trigger.isInsert) {
                prepareDataForInsert(newList);
            }  
        }
        if (Trigger.isAfter) {
            if (Trigger.isInsert) {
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
        Set<Id> accountIds = getAccountIdsFromProductOfferings(records);
        
        if (accountIds.isEmpty()) {
            return productToPolicyMap;
        }
        
        Map<Id, Account> accountMap = queryAccounts(accountIds);
        for (Product_Offering__c product : records) {
            if (product.Master_Account__c != null && accountMap.containsKey(product.Master_Account__c)) {
                VRNA__Policy__c newPolicy = createPolicy(accountMap.get(product.Master_Account__c), product);
                productToPolicyMap.put(product.Id, newPolicy);
            }
        }
        
        insertPolicies(productToPolicyMap.values());
        return productToPolicyMap;
    }
    
    private static Set<Id> getAccountIdsFromProductOfferings(List<Product_Offering__c> records) {
        Set<Id> accountIds = new Set<Id>();
        
        // Collect all unique Master Account IDs from Product Offerings
        for (Product_Offering__c product : records) {
            if (product.Master_Account__c != null) {
                accountIds.add(product.Master_Account__c);
            }
        }
        return accountIds;
    }
    
    private static Map<Id, Account> queryAccounts(Set<Id> accountIds) {
        return new Map<Id, Account>([
            SELECT Id, Name, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, 
            Agency__c, Branch__c, VRNA__House_Account__c, 
            VRNA__Account_Department__c, RecordType.DeveloperName 
            FROM Account 
            WHERE Id IN :accountIds
        ]);
    }
    
    private static VRNA__Policy__c createPolicy(Account relatedAccount, Product_Offering__c product) {
        VRNA__Policy__c newPolicy = new VRNA__Policy__c();
        
        setPolicyRecordTypeAndDepartment(newPolicy, relatedAccount);
        
        newPolicy.VRNA__Account__c = relatedAccount.Id;
        newPolicy.VRNA__Policy_Type__c = product.Policy_Type__c;
        newPolicy.Cross_Sell__c = true;
        newPolicy.VRNA__Status__c = STATUS_PRE_QUALIFICATION;
        newPolicy.Cross_Sell_Source__c = CROSS_SELL_SOURCE;
        newPolicy.VRNA__House__c = relatedAccount.VRNA__House_Account__c ? true : false; 
        newPolicy.VRNA__Primary_Producer__c = relatedAccount.VRNA__House_Account__c ? null : relatedAccount.VRNA__Primary_Producer__c;
        newPolicy.VRNA__Account_Manager__c = relatedAccount.VRNA__Account_Manager__c;
        newPolicy.VRNA__Branch__c = relatedAccount.Branch__c;
        newPolicy.VRNA__Agency__c = relatedAccount.Agency__c;
        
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
    
    private static void insertPolicies(List<VRNA__Policy__c> policies) {
        if (!policies.isEmpty()) {
            List<Database.SaveResult> results = Database.insert(policies, false);
            logSaveResults(results);
        }
    }
    
    // Log save results, handling errors in bulk
    private static void logSaveResults(List<Database.SaveResult> results) {
        List<String> errorMessages = new List<String>();
        
        // Check if there were any errors during the DML operation
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                errorMessages.add('Failed to save record. Errors: ' + result.getErrors());
            }
        }
        
        // If there are any errors, log them
        if (!errorMessages.isEmpty()) {
            Logger.error(String.join(errorMessages, '\n'));
            Logger.saveLog();
        }
    }
}
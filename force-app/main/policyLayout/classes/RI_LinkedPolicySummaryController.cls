/**
 * @description       : Controller for the Linked Policies Summary LWC.
 *                      Returns a flat list of all policies linked to the same account as the current policy,
 *                      ordered by Policy / Coverage Type and expiration date (descending).
 *                      Used to display related policies on the policy record page for quick reference.
 * @author            : Arijeet
 * @group             : Policy Management
 * @last modified on  : 06-18-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_LinkedPolicySummaryController {
    
    /**
     * @description : Retrieves all policies for the given account, ordered by 
     *                Policy / Coverage Type and expiration date (descending).
     *                Returns a flat list; grouping is handled in the LWC.
     * @param accountId The Id of the account.
     * @return List<PolicyDisplay> - List of policies for the account
     */
    @AuraEnabled(cacheable=true)
    public static List<PolicyDisplay> getPoliciesOnAccount(Id accountId) {
        if (accountId == null) {
            return new List<PolicyDisplay>();
        }
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new AuraHandledException('Insufficient permissions to access Policy records.');
        }
        try {
            List<PolicyDisplay> result = new List<PolicyDisplay>();
            for (VRNA__Policy__c policy : [
                SELECT Id, Name, VRNA__Policy_Type__c, VRNA__Package_Type__c,
                       VRNA__Status__c, VRNA__Effective_Date__c, VRNA__Expiration_Date__c, 
                       VRNA__Target_Premium__c, VRNA__Initial_Premium_Amount__c, VRNA__Current_Annual_Premium__c
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :accountId
                ORDER BY VRNA__Policy_Type__c, VRNA__Expiration_Date__c DESC
            ]) {
                result.add(new PolicyDisplay(policy));
            }
            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error retrieving policies: ' + e.getMessage());
        }
    }
    
    /**
     * @description : Wrapper class for policy display data returned to the LWC.
     */
    public class PolicyDisplay {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String policyType;
        @AuraEnabled public String status;
        @AuraEnabled public Date effectiveDate;
        @AuraEnabled public Date expirationDate;
        @AuraEnabled public Decimal targetPremium;
        @AuraEnabled public Decimal initialPremium;
        @AuraEnabled public Decimal currentAnnualPremium;
        @AuraEnabled public String link;
        @AuraEnabled public Integer quoteCount;
        @AuraEnabled public Integer documentRequestCount;
        @AuraEnabled public Integer claimCount;
        @AuraEnabled public Integer changeRequestCount;
        @AuraEnabled public Integer openTasksCount;
        
        /**
         * @description : Constructor for the PolicyDisplay class.
         * @param policy The policy record to display.
         */
        public PolicyDisplay(VRNA__Policy__c policy) {
            this.id = policy.Id;
            this.name = policy.Name;
            if (policy.VRNA__Package_Type__c != null && policy.VRNA__Package_Type__c != 'MonoLine') {
                this.policyType = policy.VRNA__Package_Type__c + ' - ' + policy.VRNA__Policy_Type__c;
            } else {
                this.policyType = policy.VRNA__Policy_Type__c;
            }
            this.status = policy.VRNA__Status__c;
            this.effectiveDate = policy.VRNA__Effective_Date__c;
            this.expirationDate = policy.VRNA__Expiration_Date__c;
            this.targetPremium = policy.VRNA__Target_Premium__c;
            this.initialPremium = policy.VRNA__Initial_Premium_Amount__c;
            this.currentAnnualPremium = policy.VRNA__Current_Annual_Premium__c;
            this.link = URL.getOrgDomainUrl().toExternalForm() + '/' + policy.Id;
            this.quoteCount = getQuoteCount(policy.Id);
            this.documentRequestCount = getDocumentRequestCount(policy.Id);
            this.claimCount = getClaimCount(policy.Id);
            this.changeRequestCount = getChangeRequestCount(policy.Id);
            this.openTasksCount = getOpenTasksCount(policy.Id);
        }
    }

    private static Integer getQuoteCount(Id policyId) {
        try {
            if (!Schema.sObjectType.Quote__c.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Quote records.');
            }
            return [SELECT COUNT() FROM Quote__c WHERE Policy__c = :policyId];
        } catch (Exception e) {
            return 0;
        }
    }

    private static Integer getDocumentRequestCount(Id policyId) {
        try {
            if (!Schema.sObjectType.Document_Request__c.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Document Request records.');
            }
            return [SELECT COUNT() FROM Document_Request__c WHERE Policy__c = :policyId];
        } catch (Exception e) {
            return 0;
        }
    }

    private static Integer getClaimCount(Id policyId) {
        try {
            if (!Schema.sObjectType.VRNA__Claims__c.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Claim records.');
            }
            return [SELECT COUNT() FROM VRNA__Claims__c WHERE VRNA__Policy__c = :policyId];
        } catch (Exception e) {
            return 0;
        }
    }

    private static Integer getChangeRequestCount(Id policyId) {
        try {
            if (!Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Change Request records.');
            }
            return [SELECT COUNT() FROM VRNA__Change_Request_Endorsement__c WHERE VRNA__Policy__c = :policyId];
        } catch (Exception e) {
            return 0;
        }
    }

    private static Integer getOpenTasksCount(Id policyId) {
        try {
            if (!Schema.sObjectType.Task.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Task records.');
            }
            return [SELECT COUNT() FROM Task WHERE WhatId = :policyId AND Status != 'Completed'];
        } catch (Exception e) {
            return 0;
        }
    }
}
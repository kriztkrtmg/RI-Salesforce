/**
 * @description Scheduler class for updating all policy risk flags in one go
 * This class provides methods to evaluate and update all risk flags for policies
 * in a batched manner, collecting all changes before performing updates.
 */
public with sharing class RI_PolicyRiskFlaggingScheduler implements Schedulable, Database.Batchable<sObject> {
    /**
     * @description Batchable start method
     * @param context BatchableContext
     * @return Database.QueryLocator
     */
    public Database.QueryLocator start(Database.BatchableContext context) {
        String query =
            'SELECT Id, ' +
            'VRNA__Account__c, ' +
            'VRNA__Policy_Type__c, ' +
            'VRNA__Package_Type__c, ' +
            'VRNA__Initial_Premium_Amount__c, ' +
            'VRNA__Prior_Expired_Policy__c, ' +
            'VRNA__Primary_Producer__c, ' +
            'VRNA__Issuing_Carrier__c, ' +
            'Billed_Via_Broker__c, ' +
            'Risk_Review_Call_Outcome_Logged__c, ' +
            'VRNA__Prior_Expired_Policy__r.VRNA__Current_Annual_Premium__c, ' +
            'VRNA__Prior_Expired_Policy__r.VRNA__Annualized_Premium__c, ' +
            'VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__c, ' +
            'VRNA__Prior_Expired_Policy__r.VRNA__Agency_Business_Type__c, ' +
            'VRNA__Prior_Expired_Policy__r.VRNA__Expiration_Date__c, ' +
            'Payment_Related_Risk__c, ' +
            'Engagement_Related_Risk__c, ' +
            'Claims_Related_Risk__c, ' +
            'Coverage_Related_Risk__c, ' +
            'Carrier_Related_Risk__c, ' +
            'People_Related_Risk__c, ' +
            'Documents_Related_Risk__c, ' +
            'Risk_Profile_Related_Risk__c, ' +
            'Service_Related_Risks__c, ' +
            'Prior_Term_Claims_Related_Risk__c, ' +
            'Producer_Changed_Date__c, ' +
            'CSR_Changed_Date__c, ' +
            'Account_Manager_Changed_Date__c, ' +
            'VRNA__Effective_Date__c, ' +
            'VRNA__Expiration_Date__c, ' +
            'Active_Policy__c, ' +
            'Risk_Category__c ' +
            'FROM VRNA__Policy__c ' +
            'WHERE CCV_Policy__c = FALSE ' +
            'AND VRNA__Expiration_Date__c > TODAY ' +
            'AND VRNA__Status__c != \'Not Written (Not Sold)\'';

        return Database.getQueryLocator(query);
    }

    /**
     * @description Batchable execute method
     * @param context BatchableContext
     * @param scope List of policies to process
     */
    public void execute(Database.BatchableContext context, List<VRNA__Policy__c> scope) {
        if (scope.isEmpty()) {
            return;
        }

        // Collect all policies that need updates
        Map<Id, VRNA__Policy__c> policiesToUpdate = new Map<Id, VRNA__Policy__c>();

        // Process each risk type and collect changes
        policiesToUpdate = RI_CarrierRelatedRiskFlaggingHelper.processCarrierRelatedRiskFlags(scope, policiesToUpdate);
        policiesToUpdate = RI_ClaimsRelatedRiskFlaggingHelper.processClaimsRelatedRiskFlags(scope, policiesToUpdate);
        policiesToUpdate = RI_CoverageRelatedRiskFlaggingHelper.processCoverageRelatedRiskFlags(
            scope,
            policiesToUpdate
        );
        policiesToUpdate = RI_EngagementRelatedRiskFlaggingHelper.processEngagementRelatedRiskFlags(
            scope,
            policiesToUpdate
        );
        policiesToUpdate = RI_PaymentRelatedRiskFlaggingHelper.processPaymentRelatedRiskFlags(scope, policiesToUpdate);
        policiesToUpdate = RI_PeopleRelatedRiskFlaggingHelper.processPeopleRelatedRiskFlags(scope, policiesToUpdate);
        policiesToUpdate = RI_ServiceRelatedRiskFlaggingHelper.processServiceRelatedRiskFlags(scope, policiesToUpdate);
        policiesToUpdate = RI_PriorTermClaimsHelper.processPriorTermClaims(scope, policiesToUpdate);

        List<VRNA__Policy__c> policiesToUpdateList = policiesToUpdate.values();

        // Update risk categories based on all risk flags
        policiesToUpdateList = RI_PolicyRiskCategoryHelper.evaluateUpdatedRiskCategory(policiesToUpdateList);

        // Perform the final update
        if (!policiesToUpdateList.isEmpty()) {
            Database.update(policiesToUpdateList, false);
        }
    }

    /**
     * @description Batchable finish method
     * @param context BatchableContext
     */
    public void finish(Database.BatchableContext context) {
        Logger.info('Policy Risk Flagging batch job completed successfully');
        Logger.saveLog();
    }

    /**
     * @description Schedulable execute method that starts the batch job. This method is called when the scheduler
     * runs the job, either manually or on a scheduled basis.
     *
     * @param schedulableContext The schedulable context provided by the platform
     */
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this, 50);
    }
}

public class RI_PolicyRemarketScheduler implements Database.Batchable<sObject>, Schedulable{ 

    public Database.QueryLocator start(Database.BatchableContext batchableContext){
        Date expirationStartDate = System.today();
        Date expirationDateThresholdWrittenPC = expirationStartDate.addDays(90);
        Date expirationDateThresholdWrittenPL = expirationStartDate.addDays(60);
        String query = 'SELECT ' + getFields() + ' FROM VRNA__Policy__c ' +
            'WHERE RecordType.DeveloperName IN (\'Written_P_and_C\', \'Written_PL\') ' +
            'AND VRNA__Superseded_By__c = null ' +
            'AND Cloned_for_remarketing__c != true ' +
            'AND ((RecordType.DeveloperName = \'Written_P_and_C\' AND VRNA__Expiration_Date__c <= :expirationDateThresholdWrittenPC) ' +
            'OR (RecordType.DeveloperName = \'Written_PL\' AND VRNA__Expiration_Date__c <= :expirationDateThresholdWrittenPL)) ' +
            'AND VRNA__Status__c IN (\'New\', \'Renewal\', \'Pending Cancellation\') ' +
            'AND CCV_Policy__c = false';    

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies){
        List<VRNA__Policy__c> policiesToClone = new List<VRNA__Policy__c>();
        Map<VRNA__Policy__c, VRNA__Policy__c> originalVsCloned = new Map<VRNA__Policy__c, VRNA__Policy__c>();
        for (VRNA__Policy__c originalPolicy : policies){
            if(originalPolicy.VRNA__Expiration_Date__c != originalPolicy.VRNA__Effective_Date__c) {
                VRNA__Policy__c clonedPolicy = RI_PolicyHelper.getPolicyClonedForRemarket(originalPolicy);
            	originalVsCloned.put(originalPolicy, clonedPolicy);
            	policiesToClone.add(clonedPolicy);   
            }
        }
        if (!policiesToClone.isEmpty()){

            List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>();
            List<Database.SaveResult> insertResults = Database.insert (policiesToClone, false);
            for (VRNA__Policy__c original : originalVsCloned.keySet()){
                if (originalVsCloned.get(original).Id != null){
                    original.VRNA__Superseded_By__c = originalVsCloned.get(original).Id;
                    original.Cloned_for_remarketing__c = true;
                    policiesToUpdate.add(original);
                }
            }

            List<Database.SaveResult> updateResults = Database.update (policiesToUpdate, false);
            Logger.info('PolicyRemarketBatch Batch');
            Logger.info(JSON.serialize(insertResults));
            Logger.info(JSON.serialize(updateResults));
        }
        Logger.saveLog();
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('PolicyRemarketBatch Batch completed');
        Logger.saveLog();
    }
    
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }
    
    private String getFields(){
        return 'OwnerId,Name,RecordTypeId,VRNA__Account_Manager__c,VRNA__Account__c,VRNA__Address_1__c,VRNA__Address_2__c,VRNA__Agency_Fee_Commissionable__c,VRNA__Agency_Percent__c,VRNA__Agency__c,VRNA__Billing_Company__c,VRNA__Billing_Frequency__c,VRNA__Billing_Type__c,VRNA__Branch__c,VRNA__Business_Phone__c,VRNA__City__c,VRNA__Commission_Rates_Inserted__c,VRNA__Corporation__c,VRNA__Create_Commission_Records__c,VRNA__Date_First_Written__c,VRNA__Date_Sold__c,VRNA__Department__c,VRNA__Effective_Date__c,VRNA__Expected_Close_Date__c,VRNA__Expiration_Date__c,VRNA__First_Named_Insured__c,VRNA__House__c,VRNA__Individual__c,VRNA__Initial_Agency_Commission__c,VRNA__Initial_Premium_Amount__c,VRNA__Issuing_Carrier__c,VRNA__Joint_Venture__c,VRNA__LLC__c,VRNA__LOBs_Parent_Policy__c,VRNA__Non_Admitted__c,VRNA__Not_for_Profit_Organization__c,VRNA__Package_Type__c,VRNA__Partnership__c,VRNA__PolicyComm_External_ID__c,VRNA__PolicySubComm_External_ID__c,VRNA__Policy_Issuing_State__c,VRNA__Policy_Issuing_State_picklist__c,VRNA__Policy_Number__c,VRNA__Policy_PolicyType_ExcessIndicator_A__c,VRNA__Policy_PolicyType_UmbrellaIndicator_A__c,VRNA__Policy_Type__c,VRNA__Postal_Code__c,VRNA__Primary_Producer__c,VRNA__Prior_Expired_Policy__c,VRNA__State_txt__c,VRNA__Status__c,VRNA__Stop_Validation__c,VRNA__Subchapter_S_Corporation__c,VRNA__Target_Commission__c,VRNA__Target_Premium__c,VRNA__Trust__c,VRNA__X_Date_in_the_Past__c,VRNA__Total_Endorsement_Premium_2__c,VRNA__Policy_History_Bypass_Flag__c,VRNA__Prior_Policy_Status__c,VRNA__Policy_Description__c,Policy_Notes__c,VRNA__Annualized_Commission__c,VRNA__Annualized_Premium__c,VRNA__Broker__c,VRNA__Agency_Code__c,VRNA__Total_Claims_Paid__c,VRNA__Producer_Commission_Rates_Inserted__c,VRNA__Is_Managed_Policy__c,VRNA__Country_Insured__c,VRNA__Download_Company_Product_Code__c,VRNA__Homeowner_Policy_Type__c,VRNA__Agency_Business_Type__c,VRNA__Carrier_Business_Type__c,VRNA__Child_Lobs__c,VRNA__Commission_Basis__c,VRNA__Exclude_Policy_from_Download__c,VRNA__Is_Policy_Updated__c,VRNA__Override_Agency_Commission_Rules__c,VRNA__Split_Type__c,VRNA__MGA_Code__c,VRNA__Override_Producer_Commission_Rules__c,VRNA__Prior_Policy_Expiration_Date__c,VRNA__Producer_Commission_Rule_Ids__c,VRNA__Producer_Commission_Type__c,VRNA__Producer_Commission_Url_Id__c,VRNA__Producer_Sub_Code__c,VRNA__Grandfathered_Plan__c,VRNA__Non_revenue__c,VRNA__Union_Plan__c,VRNA__Voluntary_Plan__c,VRNA__X5500_Filing__c,VRNA__Migrated_to_Certificial__c,VRNA__Billing_Company_Fee_Commissionable__c,Agent_of_Record__c,Approval_Status__c,Commission_Status__c,Migration_Source__c,Submitted_Date__c,Cloned_for_remarketing__c,Payment_Type__c';
    }

}
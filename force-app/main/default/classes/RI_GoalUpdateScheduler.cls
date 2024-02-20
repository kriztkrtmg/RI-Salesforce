public class RI_GoalUpdateScheduler implements Database.Batchable<sObject>, Schedulable{ 

    public Database.QueryLocator start(Database.BatchableContext batchableContext){
        Date today = System.today();
        
        // Get current month's goal
        String query = 'SELECT ' + getFields() + ' FROM Goal__c';    

        // Get agency members from that goal object^^

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext batchableContext, List<VRNA__Policy__c> policies){

        //For User__c from Agency_Member__c

        //Get all policies that has effective date that falls upon this month
        //-> Calculate total premium amount

        //Get all partners that has created date that falls upon this month
        //-> calculate total number of partners
        
        //Get all Task with record type In_Person_Meeting that has Visit date of this month(View GoalHelper to see how they are categorized)
        //->Calculate completed tasks & Scheduled tasks-- Check Jira story 

       System.debug('Batch started');
    }

    public void finish(Database.BatchableContext batchableContext){
        Logger.info('RI_GoalUpdateScheduler Batch completed');
        Logger.saveLog();
    }
    
    public void execute(SchedulableContext schedulableContext) {
        Database.executeBatch(this);
    }
    
    private String getFields(){
        return 'Id, Agency_Member__c';
    }

}
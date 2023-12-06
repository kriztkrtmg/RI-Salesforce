@SuppressWarnings('PMD.EmptyStatementBlock')
public class RI_AgencyTriggerHandler {
    //  Part A: An Interface
    interface HandleTrigger {
        void handle(Agency__c[] history, Agency__c[] current);
    }
    
    static Type[] vTable = new Type[] {
        DoNothing.class, // Before Insert
        DoNothing.class,  // After Insert
        DoNothing.class, // Before Update
        AfterUpdate.class,  // After Update
        DoNothing.class,  // Before Delete
        DoNothing.class,  // After Delete
        DoNothing.class,  // Before Undelete
        DoNothing.class  // After Undelete
    };

    public static void execute(Agency__c[] history, Agency__c[] current) {
        ((HandleTrigger)(vTable[(Trigger.isBefore?0:1)+(Trigger.isInsert?0:Trigger.isUpdate?2:Trigger.isDelete?4:6)].newInstance())).handle(history, current);
    }
    
    //  This does nothing. It acts as a placeholder and runs quickly.
    class DoNothing implements HandleTrigger {
        public void handle(Agency__c[] history, Agency__c[] current) {
            
        }
    }
    
    //  Before Insert trigger logic
    class AfterUpdate implements HandleTrigger {
        public void handle(Agency__c[] history, Agency__c[] current) {
            RI_AgencyHelper.deleteSharesForInactiveAgencies(history, current);
	    }
    }
}
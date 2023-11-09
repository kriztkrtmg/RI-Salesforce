@SuppressWarnings('PMD.EmptyStatementBlock')
public class RI_ScheduleTriggerHandler {
    //  Part A: An Interface
    interface HandleTrigger {
        void handle(VRNA__PL_Schedule__c[] history, VRNA__PL_Schedule__c[] current);
    }
    
    static Type[] vTable = new Type[] {
        DoNothing.class, // Before Insert
        AfterInsert.class,  // After Insert
        DoNothing.class, // Before Update
        DoNothing.class,  // After Update
        DoNothing.class,  // Before Delete
        DoNothing.class,  // After Delete
        DoNothing.class,  // Before Undelete
        DoNothing.class  // After Undelete
    };

    public static void execute(VRNA__PL_Schedule__c[] history, VRNA__PL_Schedule__c[] current) {
        ((HandleTrigger)(vTable[(Trigger.isBefore?0:1)+(Trigger.isInsert?0:Trigger.isUpdate?2:Trigger.isDelete?4:6)].newInstance())).handle(history, current);
    }
    
    //  This does nothing. It acts as a placeholder and runs quickly.
    class DoNothing implements HandleTrigger {
        public void handle(VRNA__PL_Schedule__c[] history, VRNA__PL_Schedule__c[] current) {
            
        }
    }
    
    //  Before Insert trigger logic
    class AfterInsert implements HandleTrigger {
        public void handle(VRNA__PL_Schedule__c[] history, VRNA__PL_Schedule__c[] current) {
            RI_ScheduleHelper.createAssetsForSchedules(current);
	    }
    }
}
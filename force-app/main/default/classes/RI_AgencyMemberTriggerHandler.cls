@SuppressWarnings('PMD.EmptyStatementBlock')
public class RI_AgencyMemberTriggerHandler {
    //  Part A: An Interface
    interface HandleTrigger {
        void handle(Agency_Member__c[] history, Agency_Member__c[] current);
    }
    
    static Type[] vTable = new Type[] {
        DoNothing.class, // Before Insert
        AfterInsert.class,  // After Insert
        DoNothing.class, // Before Update
        AfterUpdate.class,  // After Update
        DoNothing.class,  // Before Delete
        DoNothing.class,  // After Delete
        DoNothing.class,  // Before Undelete
        DoNothing.class  // After Undelete
    };

    public static void execute(Agency_Member__c[] history, Agency_Member__c[] current) {
        ((HandleTrigger)(vTable[(Trigger.isBefore?0:1)+(Trigger.isInsert?0:Trigger.isUpdate?2:Trigger.isDelete?4:6)].newInstance())).handle(history, current);
    }
    
    //  This does nothing. It acts as a placeholder and runs quickly.
    class DoNothing implements HandleTrigger {
        public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
            
        }
    }
    
    class AfterInsert implements HandleTrigger {
        public void handle(Agency_Member__c[] history, Agency_Member__c[] current) {
            RI_AgencyMemberHelper.calculateSharesForMembers(history, current);
	    }
    }
}
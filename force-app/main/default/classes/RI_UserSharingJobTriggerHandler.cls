/**
 * This class has a sharing model declared. why will the PMD not accept it....
 */
@SuppressWarnings('PMD.EmptyStatementBlock, PMD.ApexSharingViolations')
public without sharing class RI_UserSharingJobTriggerHandler {
    //  Part A: An Interface
    interface HandleTrigger {
        void handle(User_Sharing_Job__c[] history, User_Sharing_Job__c[] current);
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

    public static void execute(User_Sharing_Job__c[] history, User_Sharing_Job__c[] current) {
        ((HandleTrigger)(vTable[(Trigger.isBefore?0:1)+(Trigger.isInsert?0:Trigger.isUpdate?2:Trigger.isDelete?4:6)].newInstance())).handle(history, current);
    }
    
    //  This does nothing. It acts as a placeholder and runs quickly.
    class DoNothing implements HandleTrigger {
        public void handle(User_Sharing_Job__c[] history, User_Sharing_Job__c[] current) {
            
        }
    }
    
    //  Before Insert trigger logic
    class AfterInsert implements HandleTrigger {
        public void handle(User_Sharing_Job__c[] history, User_Sharing_Job__c[] current) {
            Database.executeBatch(new RI_DeleteSharesBatch());
	    }
    }
}
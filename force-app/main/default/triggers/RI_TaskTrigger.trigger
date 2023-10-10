trigger RI_TaskTrigger on Task (after insert, after update, after delete){
    new RI_Task(Trigger.new, Trigger.oldMap).execute();
}
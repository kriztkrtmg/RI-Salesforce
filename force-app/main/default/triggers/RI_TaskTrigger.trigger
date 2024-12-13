trigger RI_TaskTrigger on Task (before insert, after insert, before update, after update, after delete){
    new RI_Task(Trigger.new, Trigger.oldMap).execute();
}
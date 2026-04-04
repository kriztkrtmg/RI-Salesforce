/**
 * @description       : Trigger to handle Account object.
 * @author            : Ranjan Koirala
 * @group             : Trigger Framework
 * @last modified on  : 07-14-2025
 * @last modified by  : Ranjan Koirala
 **/

/**
 * Trigger methods:
 * A. BEFORE:
 *      I. INSERT
 *          a. [populateNormalizedPhoneField] - Populates the Account's Normalized phone before it is inserted using Account's Phone field
 *          a. [updateRecordTypeInitial] - Updates record type initial field during update
 *      II. UPDATE
 *          a. [populateNormalizedPhoneField] - Populates the Account's Normalized phone before it is updated when Account's Phone field is modified
 *          a. [updateRecordTypeInitial] - Updates record type initial field during update
 *      III. DELETE
 *          a. 
 * B. AFTER:
 *      I. INSRET
 *          a.
 *      II. UPDATE
 *          a.
 *      III. DELETE
 *          a. 
 */

trigger RI_AccountTrigger on Account(
    before insert,
    before update,
    after insert,
    after update,
    before delete,
    after delete,
    after undelete
) {

    if(RI_Trigger_Controller.isDisabled){
        return;
    }

    TF_TriggerHandlerFactory.execute(new TF_AccountTriggerHandler());

    RI_Account handler;
    if(Trigger.isDelete){
        handler = new RI_Account(Trigger.old, Trigger.newMap);
    }
    else{
        handler = new RI_Account(Trigger.new, Trigger.oldMap);
    }

    if(trigger.isBefore){
        if(trigger.isInsert){

        }
        if(trigger.isUpdate){

        }
        if(trigger.isInsert || trigger.isUpdate){
            handler.populateNormalizedPhoneField()
                    .updateRecordTypeInitial();
        }
        if(trigger.isDelete){

        }
    }
    else if(trigger.isAfter){
        if(trigger.isInsert){

        }
        if(trigger.isUpdate){

        }
        if(trigger.isInsert || trigger.isUpdate){

        }
        if(trigger.isDelete){

        }
    }
}

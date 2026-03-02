/**
 * @description       : Trigger to handle Contact object.
 * @author            : Renegade Development Team
 * @group             : Trigger Framework
 * @last modified on  : 01-20-2026
 * @last modified by  : Renegade Development Team
 **/

trigger ContactTrigger on Contact(
    before insert,
    before update,
    after insert,
    after update,
    before delete,
    after delete,
    after undelete
) {
    TF_TriggerHandlerFactory.execute(new TF_ContactTriggerHandler());
}
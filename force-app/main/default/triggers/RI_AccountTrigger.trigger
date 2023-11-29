/**
 * AFTER:
 * 		INSERT:
 * 			a. [populateCountyFieldInAccountOnInsert] - Method to update County field in account by making request to Google API. 
 * 		UPDATE:
 * 			b. [populateCountyFieldInAccountOnAddressUpdate] - Method to update County field in account by making request to Google API.
 * 
 */
trigger RI_AccountTrigger on Account (after insert, after update) {
new RI_Account(Trigger.New, Trigger.oldMap).execute();
}
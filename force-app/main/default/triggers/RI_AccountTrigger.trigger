/**
 * AFTER:
 * 		INSERT:
 * 			a. [populateCountyFieldInAccountOnInsert] - Method to update County field in account by making request to Google API. 
 * 			b. [shareAccountWithAgencyMembers] - Method to share the Account record with Agency members that belong to same Agency
 * 		UPDATE:
 * 			b. [populateCountyFieldInAccountOnAddressUpdate] - Method to update County field in account by making request to Google API.
 * 
 */
trigger RI_AccountTrigger on Account (after insert, after update) {
	new RI_Account(Trigger.New, Trigger.oldMap).execute();
}
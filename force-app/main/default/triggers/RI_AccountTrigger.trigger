/**
 * AFTER:
 * 		INSERT:
 * 			a. [populateCountyFieldInAccountOnInsert] - Method to update County field in account by making request to Google API.
 * 			b. [shareAccountWithAgencyMembers] - Method to share IBLF records with Agency Members
 * 		UPDATE:
 * 			a. [populateCountyFieldInAccountOnAddressUpdate] - Method to update County field in account by making request to Google API.
 * 			b. [shareAccountWithAgencyMembers] - Method to share IBLF records with Agency Members (for owner updated IBLF records)
 *
 */
trigger RI_AccountTrigger on Account(after insert, after update, before insert, before update) {
    // RI_Account.execute(Trigger.old, Trigger.new);
}

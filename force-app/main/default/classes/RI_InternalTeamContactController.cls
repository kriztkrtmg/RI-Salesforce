public with sharing class RI_InternalTeamContactController {
	@AuraEnabled(cacheable=true)
	public static List<Contact> getFilteredContacts(Id recordId) {
		User user = [SELECT UserRole.DeveloperName FROM User WHERE Id = :UserInfo.getUserId()];

		List<String> restrictRoles = new List<String>{ 'Platform_Agent', 'Agency_Staff' };

		List<Contact> contacts;

		System.debug('user : ' + user.UserRole.DeveloperName);

		if (user.UserRole != null && !restrictRoles.contains(user.UserRole.DeveloperName)) {
			contacts = [
				SELECT Id, Name, Title, Email, Phone
				FROM Contact
				WHERE AccountId = :recordId
			];
		} else {
			contacts = [
				SELECT Id, Name, Title, Email, Phone
				FROM Contact
				WHERE AccountId = :recordId AND RecordType.DeveloperName != 'Carrier_Internal_Team'
			];
		}

		return contacts;
	}
}

public class RI_User_UpdateProfile implements Database.Batchable<sObject> {
	private Id initialProfileId;
	private Id finalProfileId;
	public RI_User_UpdateProfile(String initialProfileName, String finalProfileName) {
		this.initialProfileId = [SELECT Id FROM Profile WHERE Name = :initialProfileName].Id;
		this.finalProfileId = [SELECT Id FROM Profile WHERE Name = :finalProfileName].Id;
	}

	public Database.QueryLocator start(Database.BatchableContext batchableContext) {
		String query = 'SELECT Id, ProfileId FROM User WHERE ProfileId = :initialProfileId';
		return Database.getQueryLocator(query);
	}

	public void execute(Database.BatchableContext batchableContext, List<User> users) {
		List<User> usersToUpdate = new List<User>();
		if (initialProfileId != null && finalProfileId != null && initialProfileId != finalProfileId) {
			for (User user : users) {
				user.ProfileId = finalProfileId;
				usersToUpdate.add(user);
			}
		}

		if (!usersToUpdate.isEmpty()) {
			List<Database.SaveResult> updateResults = Database.update(usersToUpdate, false);
			Logger.info('RI_User_UpdateProfile Batch');
			Logger.info(JSON.serialize(updateResults));
			Logger.saveLog();
		}
	}

	public void finish(Database.BatchableContext batchableContext) {
		Logger.info('RI_User_UpdateProfile Batch Completed');
		Logger.saveLog();
	}
}

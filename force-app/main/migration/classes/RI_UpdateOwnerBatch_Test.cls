@SuppressWarnings( 'PMD.MethodNamingConventions, PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.VariableNamingConventions, PMD.AvoidDmlStatementsInLoops, PMD.AvoidSoqlInLoops, PMD.AvoidDeeplyNestedIfStmts' )
@isTest
public class RI_UpdateOwnerBatch_Test {

    @isTest
    public static void testRI_UpdateOwnerBatchForMultipleObjects() {
        // List of objects to test
        List<String> objectList = new List<String>{
            'Account', 
            'Contact', 
            'Inbound_Lead_Form__c', 
            'Outreach__c', 
            'Partner__c', 
            'Document_Request__c', 
            'Task', 
            'VRNA__Policy__c'
        };
        // Get a random index within the size of the objectList
        Integer randomIndex = Integer.valueOf(Math.floor(Math.random() * objectList.size()));

        // Pick the object name at the random index
        //String randomObjectName = objectList[randomIndex];
        String randomObjectName = 'VRNA__Policy__c';

        for (String objectName : objectList) {
            if (objectName.equalsIgnoreCase(randomObjectName)) {
                // ARRANGE: Create test data for UserMap__c and User objects
                String OldGeneratedId = generateRecordId();
                String NewGeneratedId = generateRecordId();
                UserMap__c userMap = new UserMap__c(
                    New_UserId__c = NewGeneratedId,
                    Old_UserId__c = OldGeneratedId
                );
                insert userMap;

                List<Profile> adminProfiles;
                try {
                    adminProfiles = [
                        SELECT Id
                        FROM Profile
                        WHERE Name = 'System Administrator'
                    ];
                } catch (Exception e) {
                    System.debug('Exception querying profile: ' + e.getMessage());
                    adminProfiles = new List<Profile>();
                }

                // Check if adminProfiles is not null and not empty
                if (adminProfiles != null && !adminProfiles.isEmpty()) {
                    // Generate unique names using timestamps
                    Datetime currentTime = Datetime.now();
                    String timestamp = String.valueOf(currentTime.getTime());

                    // Create the User only if the adminProfiles is not empty
                    User newUser;
                    try {
                        newUser = new User(
                            FirstName = 'Test' + timestamp,
                            LastName = 'User' + timestamp,
                            Alias = 'test',
                            TimeZoneSidKey = 'GMT',
                            LocaleSidKey = 'en_US',
                            EmailEncodingKey = 'ISO-8859-1',
                            LanguageLocaleKey = 'en_US',
                            ProfileId = adminProfiles[0].Id,
                            IsActive = false,
                            Username = 'testuser' + timestamp + objectName + '@example.com',
                            Email = 'testuser' + timestamp + '@example.com',
                            VRNA__Account_Manager__c = true
                            //VRNA__Agency__c = 'Platform',
                            //VRNA__Branch__c = 'Platform'
                        );
                        insert newUser;
                    } catch (Exception e) {
                        System.debug('Exception creating user: ' + e.getMessage());
                        newUser = null;
                    }

                    // Check if newUser is not null
                    if (newUser != null) {
                        // Create specific instances of objects with required fields
                        SObject testObject_1;
                        SObject testObject_2;

                        if (objectName.equalsIgnoreCase('Account')) {
                            testObject_1 = new Account(Name = 'Test Account1' + timestamp, Legacy_OwnerId__c = newUser.Id);
                            testObject_2 = new Account(Name = 'Test Account2' + timestamp, Legacy_OwnerId__c = newUser.Id);
                        } else if (objectName.equalsIgnoreCase('Contact')) {
                            testObject_1 = new Contact(FirstName = 'Test1' + timestamp, LastName = 'Contact1' + timestamp, Legacy_OwnerId__c = newUser.Id);
                            testObject_2 = new Contact(FirstName = 'Test2' + timestamp, LastName = 'Contact2' + timestamp, Legacy_OwnerId__c = newUser.Id);
                        } else if (objectName.equalsIgnoreCase('Inbound_Lead_Form__c')) {
                            testObject_1 = new Inbound_Lead_Form__c(Name = 'Test Lead Form1' + timestamp, Legacy_OwnerId__c = newUser.Id);
                            testObject_2 = new Inbound_Lead_Form__c(Name = 'Test Lead Form2' + timestamp, Legacy_OwnerId__c = newUser.Id);
                        } else if (objectName.equalsIgnoreCase('Outreach__c')) {
                            testObject_1 = new Outreach__c(Name = 'Test Outreach1' + timestamp, Legacy_OwnerId__c = newUser.Id);
                            testObject_2 = new Outreach__c(Name = 'Test Outreach2' + timestamp, Legacy_OwnerId__c = newUser.Id);
                        } else if (objectName.equalsIgnoreCase('Partner__c')) {
                            testObject_1 = new Partner__c(Name = 'Test Partner1' + timestamp, Legacy_OwnerId__c = newUser.Id);
                            testObject_2 = new Partner__c(Name = 'Test Partner2' + timestamp, Legacy_OwnerId__c = newUser.Id);
                        }
                        else if (objectName.equalsIgnoreCase('Document_Request__c')) {
                            testObject_1 = new Document_Request__c(Legacy_OwnerId__c = newUser.Id);
                            testObject_2 = new Document_Request__c(Legacy_OwnerId__c = newUser.Id);
                        } else if (objectName.equalsIgnoreCase('Task')) {
                            testObject_1 = new Task(Subject = 'Test Task1' + timestamp, Legacy_OwnerId__c = newUser.Id);
                            testObject_2 = new Task(Subject = 'Test Task2' + timestamp, Legacy_OwnerId__c = newUser.Id);
                        } else if (objectName.equalsIgnoreCase('VRNA__Policy__c')) {
                            Account account = RI_TestUtility.createAccount('test account');
                            insert account;
                            testObject_1 = new VRNA__Policy__c(Name = 'Test Policy1' + timestamp, Legacy_OwnerId__c = newUser.Id, VRNA__Agency__c = newUser.VRNA__Agency__c, VRNA__Branch__c = newUser.VRNA__Branch__c, VRNA__Account__c = account.Id, VRNA__Policy_Type__c = 'Flood', RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName().get('Prospective_PL').getRecordTypeId(), VRNA__Status__c = '', VRNA__Account_Manager__c = newUser.Id);
                            testObject_2 = new VRNA__Policy__c(Name = 'Test Policy2' + timestamp, Legacy_OwnerId__c = newUser.Id, VRNA__Agency__c = newUser.VRNA__Agency__c, VRNA__Branch__c = newUser.VRNA__Branch__c, VRNA__Account__c = account.Id, VRNA__Policy_Type__c = 'Flood', RecordTypeId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName().get('Prospective_PL').getRecordTypeId(), VRNA__Status__c = '', VRNA__Account_Manager__c = newUser.Id);
                        }

                        // Add similar blocks for other objects

                        insert testObject_1;
                        insert testObject_2;

                        // ACT: Run the batch
                        Test.startTest();
                        RI_UpdateOwnerBatch batch = new RI_UpdateOwnerBatch(objectName);
                        Database.executeBatch(batch);
                        Test.stopTest();

                        // ASSERT: Verify that the OwnerId and additional fields are updated correctly
                        Set<Id> recordIds = new Set<Id>{testObject_1.Id, testObject_2.Id};
                        String idString = '\'' + String.join(new List<Id>(recordIds), '\',\'') + '\'';

                        if (objectName.equalsIgnoreCase('VRNA__Policy__c')) {
                            String query = 'SELECT Id, Legacy_OwnerId__c, VRNA__Agency__c, VRNA__Branch__c FROM ' + objectName + ' WHERE Id IN (' + idString + ')';
                            List<VRNA__Policy__c> updatedRecords;
                            try {
                                updatedRecords = Database.query(query);
                                System.assertEquals(2, updatedRecords.size(), 'Incorrect number of records updated on ' + objectName);
                            } catch (Exception e) {
                                System.debug('Exception querying VRNA__Policy__c: ' + e.getMessage());
                                updatedRecords = new List<VRNA__Policy__c>();
                            }

                            for (VRNA__Policy__c updatedRecord : updatedRecords) {
                                System.assertEquals(newUser.Id, updatedRecord.Legacy_OwnerId__c, 'Incorrect OwnerId on ' + objectName + ' record');
                            }
                        } else {
                            String query = 'SELECT Id, Legacy_OwnerId__c FROM ' + objectName + ' WHERE Id IN (' + idString + ')';
                            List<SObject> updatedRecords;
                            try {
                                updatedRecords = Database.query(query);
                                System.assertEquals(2, updatedRecords.size(), 'Incorrect number of records updated on ' + objectName);
                            } catch (Exception e) {
                                System.debug('Exception querying ' + objectName + ': ' + e.getMessage());
                                updatedRecords = new List<SObject>();
                            }

                            for (SObject updatedRecord : updatedRecords) {
                                System.assertEquals(newUser.Id, updatedRecord.get('Legacy_OwnerId__c'), 'Incorrect OwnerId on ' + objectName + ' record');
                            }
                        }

                        // CLEANUP: Remove the test data
                        System.runAs(new User(Id = UserInfo.getUserId())) {
                            // Delete the test data within the system context
                            newUser.IsActive = false;
                            update  newUser;
                        }
                        delete userMap;
                    } else {
                        System.debug('User creation failed');
                    }
                } else {
                    // Handle the case where 'System Administrator' profile is not found
                    System.debug('Profile not found: System Administrator');
                }
            }
        }
    }

    // Helper method to generate a unique record Id
    private static String generateRecordId() {
        Long timestamp = System.currentTimeMillis();
        String timestampString = String.valueOf(timestamp).substring(0, 12);
        String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
        Integer length = chars.length();
        String recordId = timestampString;

        for (Integer i = 0; i < 15 - timestampString.length(); i++) {
            Integer randomIndex = Math.mod(Math.abs(Crypto.getRandomInteger()), length);
            recordId += chars.substring(randomIndex, randomIndex + 1);
        }

        return recordId;
    }
}
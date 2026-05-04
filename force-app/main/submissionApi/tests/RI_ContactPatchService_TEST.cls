@IsTest
private class RI_ContactPatchService_TEST {
    @TestSetup
    static void setup() {
        Account a = new Account(
            Name = 'CC Test',
            Legacy_AccountId__c = 'acc-cc',
            VRNA__First_Name__c = 'C',
            VRNA__Last_Name__c = 'U',
            VRNA__Email__c = 'cc@example.com',
            Phone = '5550003333'
        );
        insert a;
        Contact c = new Contact(
            AccountId = a.Id,
            Legacy_ContactId__c = 'ctc-cc-1',
            FirstName = 'Original',
            LastName = 'Name',
            Email = 'orig@example.com'
        );
        insert c;
    }

    @IsTest
    static void patchesConsentAndRole() {
        RI_ContactPatchDTO dto = new RI_ContactPatchDTO();
        dto.role = 'spouse';
        dto.consent = new RI_SubmissionDTO.Consent();
        dto.consent.allowEmail = true;
        dto.consent.allowVoice = false;
        dto.isPrimary = true;
        Test.startTest();
        Contact result = RI_ContactPatchService.patch('ctc-cc-1', dto);
        Test.stopTest();
        Contact reloaded = [
            SELECT Contact_Role__c, Allow_Email__c, Allow_Voice__c, Is_Primary__c, FirstName
            FROM Contact
            WHERE Id = :result.Id
        ];
        System.assertEquals('spouse', reloaded.Contact_Role__c);
        System.assertEquals(true, reloaded.Allow_Email__c);
        System.assertEquals(false, reloaded.Allow_Voice__c);
        System.assertEquals(true, reloaded.Is_Primary__c);
        System.assertEquals('Original', reloaded.FirstName, 'unspecified fields unchanged');
    }

    @IsTest
    static void unknownContactThrowsConflict() {
        try {
            RI_ContactPatchService.patch('nope', new RI_ContactPatchDTO());
            System.assert(false);
        } catch (RI_ConflictException e) {
            System.assert(e.getMessage().contains('No Contact matches'), e.getMessage());
        }
    }

    @IsTest
    static void patchUpdatesAllScalarFields() {
        RI_ContactPatchDTO dto = new RI_ContactPatchDTO();
        dto.firstName = 'Updated';
        dto.lastName = 'Person';
        dto.email = 'upd@example.com';
        dto.phone = '5551112222';
        dto.mobilePhone = '5552223333';
        dto.dateOfBirth = '1985-06-15';
        dto.gender = 'female';
        dto.maritalStatus = 'married';
        dto.occupation = 'engineer';
        dto.consent = new RI_SubmissionDTO.Consent();
        dto.consent.allowTexting = true;
        Test.startTest();
        Contact result = RI_ContactPatchService.patch('ctc-cc-1', dto);
        Test.stopTest();
        Contact reloaded = [
            SELECT
                FirstName,
                LastName,
                Email,
                Phone,
                MobilePhone,
                Birthdate,
                RI_Gender__c,
                RI_Marital_Status__c,
                Occupation__c,
                AllowTexting__c
            FROM Contact
            WHERE Id = :result.Id
        ];
        System.assertEquals('Updated', reloaded.FirstName);
        System.assertEquals('Person', reloaded.LastName);
        System.assertEquals('upd@example.com', reloaded.Email);
        System.assertEquals('5551112222', reloaded.Phone);
        System.assertEquals('5552223333', reloaded.MobilePhone);
        System.assertEquals(Date.newInstance(1985, 6, 15), reloaded.Birthdate);
        // Some orgs upper-case these fields via a trigger/process, so we assert
        // the value round-tripped (case-insensitively).
        System.assertEquals('female', reloaded.RI_Gender__c == null ? null : reloaded.RI_Gender__c.toLowerCase());
        System.assertEquals(
            'married',
            reloaded.RI_Marital_Status__c == null ? null : reloaded.RI_Marital_Status__c.toLowerCase()
        );
        System.assertEquals('engineer', reloaded.Occupation__c);
        System.assertEquals(true, reloaded.AllowTexting__c);
    }

    @IsTest
    static void patchSwallowsBadDateOfBirth() {
        RI_ContactPatchDTO dto = new RI_ContactPatchDTO();
        dto.dateOfBirth = 'not-a-date';
        Test.startTest();
        Contact result = RI_ContactPatchService.patch('ctc-cc-1', dto);
        Test.stopTest();
        System.assertNotEquals(null, result, 'patch must succeed even with unparseable dateOfBirth');
    }

    @IsTest
    static void patchRequiresLegacyId() {
        try {
            RI_ContactPatchService.patch(null, new RI_ContactPatchDTO());
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('legacyContactId'), e.getMessage());
        }
    }

    @IsTest
    static void patchRequiresBody() {
        try {
            RI_ContactPatchService.patch('ctc-cc-1', null);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('PATCH body'), e.getMessage());
        }
    }
}

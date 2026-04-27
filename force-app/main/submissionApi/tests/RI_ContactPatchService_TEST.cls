@IsTest
private class RI_ContactPatchService_TEST {
    @TestSetup
    static void setup() {
        Account a = new Account(
            Name = 'CC Test',
            Legacy_AccountId__c = 'acc-cc',
            VRNA__First_Name__c = 'C', VRNA__Last_Name__c = 'U',
            VRNA__Email__c = 'cc@example.com', Phone = '5550003333'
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
            FROM Contact WHERE Id = :result.Id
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
}

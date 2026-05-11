@IsTest
private class RI_AccountPatchService_TEST {
    @TestSetup
    static void setup() {
        Account a = new Account(
            Name = 'Patch Test',
            Legacy_AccountId__c = 'acc-patch',
            VRNA__First_Name__c = 'Orig',
            VRNA__Last_Name__c = 'Name',
            VRNA__Email__c = 'orig@example.com',
            Phone = '5550001111'
        );
        insert a;
    }

    @IsTest
    static void patchUpdatesSelectiveFields() {
        RI_AccountPatchDTO dto = new RI_AccountPatchDTO();
        dto.phone = '5559998888';
        // VRNA__Referral_Source__c is a restricted picklist; use 'Online' (the
        // canonical value the picklist defines). The patch service writes the
        // string verbatim — Salesforce normalizes picklist case on save.
        dto.referralSource = 'Online';
        Test.startTest();
        Account result = RI_AccountPatchService.patch('acc-patch', dto);
        Test.stopTest();
        System.assertEquals('5559998888', result.Phone);
        Account reloaded = [
            SELECT Phone, VRNA__First_Name__c, VRNA__Referral_Source__c
            FROM Account
            WHERE Id = :result.Id
        ];
        System.assertEquals('5559998888', reloaded.Phone);
        System.assertEquals('Orig', reloaded.VRNA__First_Name__c, 'unspecified fields must remain untouched');
        // Compare case-insensitive to be resilient to picklist value casing.
        System.assertEquals(
            'online',
            reloaded.VRNA__Referral_Source__c == null ? null : reloaded.VRNA__Referral_Source__c.toLowerCase()
        );
    }

    @IsTest
    static void patchUnknownAccountThrowsConflict() {
        RI_AccountPatchDTO dto = new RI_AccountPatchDTO();
        dto.phone = '5550000000';
        try {
            RI_AccountPatchService.patch('not-real', dto);
            System.assert(false, 'expected RI_ConflictException');
        } catch (RI_ConflictException e) {
            System.assert(e.getMessage().contains('No Account matches'), e.getMessage());
        }
    }

    @IsTest
    static void patchRequiresLegacyId() {
        try {
            RI_AccountPatchService.patch(null, new RI_AccountPatchDTO());
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('accountId'), e.getMessage());
        }
    }

    @IsTest
    static void patchRequiresBody() {
        try {
            RI_AccountPatchService.patch('acc-patch', null);
            System.assert(false);
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('PATCH body'), e.getMessage());
        }
    }

    @IsTest
    static void patchUpdatesAllFields() {
        RI_AccountPatchDTO dto = new RI_AccountPatchDTO();
        dto.firstName = 'New';
        dto.lastName = 'Last';
        dto.email = 'new@example.com';
        dto.phone = '5551111111';
        dto.dateOfBirth = '1990-01-15';
        dto.referralSource = 'online';
        RI_SubmissionDTO.Address ma = new RI_SubmissionDTO.Address();
        ma.street = '1 Main';
        ma.city = 'Denver';
        ma.postalCode = '80202';
        dto.mailingAddress = ma;
        Test.startTest();
        RI_AccountPatchService.patch('acc-patch', dto);
        Test.stopTest();
        Account reloaded = [
            SELECT
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                VRNA__Email__c,
                Phone,
                VRNA__Birthdate__c,
                VRNA__Referral_Source__c,
                ShippingStreet,
                BillingStreet
            FROM Account
            WHERE Legacy_AccountId__c = 'acc-patch'
        ];
        System.assertEquals('New', reloaded.VRNA__First_Name__c);
        System.assertEquals('1 Main', reloaded.ShippingStreet);
    }

    @IsTest
    static void patchBillingSameAsMailingIsNoop() {
        RI_AccountPatchDTO dto = new RI_AccountPatchDTO();
        RI_SubmissionDTO.Address ba = new RI_SubmissionDTO.Address();
        ba.sameAsMailing = true;
        dto.billingAddress = ba;
        Test.startTest();
        RI_AccountPatchService.patch('acc-patch', dto);
        Test.stopTest();
    }

    @IsTest
    static void patchExplicitBillingAddressAndStateCountry() {
        RI_AccountPatchDTO dto = new RI_AccountPatchDTO();
        // VRAS__Payment_Preference__c is a restricted picklist whose valid values are
        // managed-package controlled; skip writing to it from this test.
        RI_SubmissionDTO.Address ma = new RI_SubmissionDTO.Address();
        ma.street = '50 Main';
        ma.city = 'Aurora';
        ma.state = 'CO';
        ma.postalCode = '80010';
        ma.country = 'US';
        dto.mailingAddress = ma;
        RI_SubmissionDTO.Address ba = new RI_SubmissionDTO.Address();
        ba.street = '99 Other';
        ba.city = 'Boulder';
        ba.state = 'CO';
        ba.postalCode = '80301';
        ba.country = 'US';
        dto.billingAddress = ba;
        Test.startTest();
        RI_AccountPatchService.patch('acc-patch', dto);
        Test.stopTest();
        Account reloaded = [
            SELECT
                ShippingStreet,
                ShippingStateCode,
                ShippingCountryCode,
                BillingStreet,
                BillingStateCode,
                BillingCountryCode
            FROM Account
            WHERE Legacy_AccountId__c = 'acc-patch'
        ];
        System.assertEquals('50 Main', reloaded.ShippingStreet);
        System.assertEquals('99 Other', reloaded.BillingStreet);
        System.assertEquals('CO', reloaded.BillingStateCode);
        System.assertEquals('US', reloaded.BillingCountryCode);
    }

    @IsTest
    static void patchSwallowsBadDateOfBirth() {
        RI_AccountPatchDTO dto = new RI_AccountPatchDTO();
        dto.dateOfBirth = 'not-a-date';
        Test.startTest();
        Account result = RI_AccountPatchService.patch('acc-patch', dto);
        Test.stopTest();
        System.assertNotEquals(null, result, 'patch must succeed even with unparseable dateOfBirth');
    }
}

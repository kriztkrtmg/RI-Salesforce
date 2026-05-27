/**
 * @description Phase A — coverage for the schema-v2 renames/additions on the
 *              outbound Account projection: `mobilePhone` (replaces cellPhone)
 *              and `county` on `mailingAddress`. Confirms symmetry with the
 *              POST request body so consumers see the same field names on the
 *              way out as they sent on the way in.
 */
@IsTest
private class RI_AccountReadDTO_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    private static Account fetchAccount(Id accountId) {
        return [
            SELECT
                Id,
                Name,
                RecordTypeId,
                RecordType.DeveloperName,
                VRNA__First_Name__c,
                VRNA__Last_Name__c,
                VRNA__Email__c,
                Phone,
                VRNA__Cell_Phone__c,
                VRNA__Birthdate__c,
                Customer_Tier__c,
                Automated_Insured_Communication__c,
                VIP_Account__c,
                DOT_Number__c,
                MC_Number__c,
                VRNA__Referral_Source__c,
                Agency__c,
                Branch__c,
                Creation_Source__c,
                VRNA__D_B_A__c,
                VRNA__Federal_TaxID__c,
                VRNA__Organization_Type__c,
                ShippingStreet,
                ShippingCity,
                ShippingStateCode,
                ShippingPostalCode,
                ShippingCountryCode,
                Mailing_County__c,
                BillingStreet,
                BillingCity,
                BillingStateCode,
                BillingPostalCode,
                BillingCountryCode,
                CreatedDate,
                LastModifiedDate,
                OwnerId,
                CreatedById,
                Owner.Username,
                Owner.Name,
                Owner.Email,
                Owner.IsActive,
                CreatedBy.Username,
                CreatedBy.Name,
                CreatedBy.Email,
                CreatedBy.IsActive,
                // Lookup relationships consumed by fromRecord via getSObject(...);
                // even though projectUser uses safeGet for most fields, the parent
                // SOQL must query the relationship to avoid SObjectException on
                // getSObject. Username/Name/Email are direct reads in projectUser.
                VRNA__Primary_Producer__c,
                VRNA__Primary_Producer__r.Username,
                VRNA__Primary_Producer__r.Name,
                VRNA__Primary_Producer__r.Email,
                CL_Account_Manager__c,
                CL_Account_Manager__r.Username,
                CL_Account_Manager__r.Name,
                CL_Account_Manager__r.Email,
                Customer_Service_Rep__c,
                Customer_Service_Rep__r.Username,
                Customer_Service_Rep__r.Name,
                Customer_Service_Rep__r.Email,
                VRNA__Sub_Producer__c,
                VRNA__Sub_Producer__r.Id,
                VRNA__Sub_Producer__r.Name,
                // projectNaics consumes Business_NAICS_Code__r via getSObject;
                // querying any single field of the relationship is enough to
                // keep getSObject from throwing SObjectException.
                Business_NAICS_Code__c,
                Business_NAICS_Code__r.NAICS_Code__c,
                Business_NAICS_Code__r.NAICS_Description__c,
                Business_NAICS_Code__r.Industry_Title__c
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];
    }

    @IsTest
    static void mobilePhoneSurfacesFromCellPhoneField() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'Mobile Test',
                Legacy_AccountId__c = 'acc-mobile-1',
                VRNA__First_Name__c = 'Mo',
                VRNA__Last_Name__c = 'Bile',
                VRNA__Email__c = 'mobile@example.com',
                Phone = '5550001111',
                VRNA__Cell_Phone__c = '5559998888'
            );
            insert a;

            Test.startTest();
            RI_AccountReadDTO dto = RI_AccountReadDTO.fromRecord(fetchAccount(a.Id));
            Test.stopTest();

            System.assertEquals('5559998888', dto.mobilePhone, 'mobilePhone should map from VRNA__Cell_Phone__c');
            System.assertEquals('5550001111', dto.phone, 'phone should map from Phone');
        }
    }

    @IsTest
    static void mobilePhoneIsNullWhenCellPhoneBlank() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'No Mobile',
                Legacy_AccountId__c = 'acc-no-mobile',
                VRNA__First_Name__c = 'No',
                VRNA__Last_Name__c = 'Mobile'
            );
            insert a;
            RI_AccountReadDTO dto = RI_AccountReadDTO.fromRecord(fetchAccount(a.Id));
            System.assertEquals(null, dto.mobilePhone, 'blank cell phone → null mobilePhone');
        }
    }

    @IsTest
    static void mailingAddressIncludesCounty() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'County Test',
                Legacy_AccountId__c = 'acc-county-1',
                VRNA__First_Name__c = 'Co',
                VRNA__Last_Name__c = 'Unty',
                ShippingStreet = '123 Main St',
                ShippingCity = 'Springfield',
                ShippingStateCode = 'IL',
                ShippingPostalCode = '62701',
                Mailing_County__c = 'Sangamon'
            );
            insert a;

            Test.startTest();
            RI_AccountReadDTO dto = RI_AccountReadDTO.fromRecord(fetchAccount(a.Id));
            Test.stopTest();

            System.assertNotEquals(null, dto.mailingAddress, 'mailingAddress should be projected');
            System.assertEquals(
                'Sangamon',
                dto.mailingAddress.county,
                'mailingAddress.county should map from Mailing_County__c'
            );
            System.assertEquals('123 Main St', dto.mailingAddress.street);
            System.assertEquals('Springfield', dto.mailingAddress.city);
        }
    }

    @IsTest
    static void mailingAddressCountyIsNullWhenFieldBlank() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'No County',
                Legacy_AccountId__c = 'acc-no-county',
                VRNA__First_Name__c = 'No',
                VRNA__Last_Name__c = 'County',
                ShippingStreet = '456 Oak Ave',
                ShippingCity = 'Other Town',
                ShippingStateCode = 'IL',
                ShippingPostalCode = '60601'
            );
            insert a;
            RI_AccountReadDTO dto = RI_AccountReadDTO.fromRecord(fetchAccount(a.Id));
            System.assertNotEquals(null, dto.mailingAddress);
            System.assertEquals(null, dto.mailingAddress.county, 'unset Mailing_County__c should surface as null');
        }
    }

    @IsTest
    static void billingAddressDoesNotCarryCounty() {
        // Billing address has no Mailing_County__c analogue — projectAddress
        // is called with `null` for county on the billing branch. Confirms
        // mailing's county isn't accidentally leaked into billing.
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'Billing Test',
                Legacy_AccountId__c = 'acc-bill-1',
                VRNA__First_Name__c = 'Bill',
                VRNA__Last_Name__c = 'Ing',
                Mailing_County__c = 'ShouldNotLeak',
                BillingStreet = '789 Bill Rd',
                BillingCity = 'BillTown',
                BillingStateCode = 'CA',
                BillingPostalCode = '90001'
            );
            insert a;
            RI_AccountReadDTO dto = RI_AccountReadDTO.fromRecord(fetchAccount(a.Id));
            System.assertNotEquals(null, dto.billingAddress);
            System.assertEquals(null, dto.billingAddress.county, 'billingAddress.county should always be null');
        }
    }
}

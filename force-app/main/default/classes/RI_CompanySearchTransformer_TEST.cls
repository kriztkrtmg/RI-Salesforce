/**
 * @description Test class for RI_CompanySearchTransformer
 * @date 2025
 */
@IsTest
private class RI_CompanySearchTransformer_TEST {
    /**
     * @description Setup test data
     */
    @TestSetup
    static void setupTestData() {
        Account carrier = RI_TestUtility.createCarrierAccount('Lemonade Insurance');
        carrier.Carrier_Short_Name__c = 'Lemonade';
        carrier.Appointment_Requirements__c = 'E&O insurance required. Background check needed.';
        carrier.Appointment_Timeline__c = '2-3 weeks processing time';
        carrier.Demotech_Rating__c = 'A';
        carrier.AMBest_Rating__c = 'A+';
        carrier.Service__c = 'service@lemonade.com';
        carrier.Claims__c = 'claims@lemonade.com';
        carrier.Underwriting__c = 'underwriting@lemonade.com';
        carrier.Fax = '555-1234';
        insert carrier;

        Carrier_Attribute__c attr1 = new Carrier_Attribute__c(
            Carrier__c = carrier.Id,
            Appointed_LOBs__c = 'Homeowners',
            Sub_LOBs__c = 'HO3',
            State__c = 'OH',
            Rater_Available__c = true,
            Commission_Percent__c = '13.5',
            Discounts__c = 'Automatic Payments Discount;Claim Free Discount'
        );
        insert attr1;
    }

    /**
     * @description Test transforming single carrier attribute record
     */
    @IsTest
    static void testTransformRecordsSingleRecord() {
        List<Carrier_Attribute__c> records = [
            SELECT
                Id,
                Carrier__c,
                Carrier__r.Name,
                Carrier__r.Carrier_Short_Name__c,
                Carrier__r.Carrier_Portal_URL__c,
                Carrier__r.VRNA__Company_Logo_URL__c,
                Carrier__r.Mailing_Address__c,
                Carrier__r.Mailing_Address_Overnight__c,
                Carrier__r.VRNA__NAIC__c,
                Carrier__r.NAIC_Group_Code__c,
                Carrier__r.VRNA__MGA_Broker_Checkbox__c,
                Carrier__r.Internal_Contact_Detail__c,
                Carrier__r.Commission_Percentage__c,
                Carrier__r.Appointment_Requirements__c,
                Carrier__r.Appointment_Timeline__c,
                Carrier__r.Quote_TAT__c,
                Carrier__r.Demotech_Rating__c,
                Carrier__r.AMBest_Rating__c,
                Carrier__r.Service__c,
                Carrier__r.Claims__c,
                Carrier__r.Underwriting__c,
                Carrier__r.Fax,
                Appointed_LOBs__c,
                Sub_LOBs__c,
                State__c,
                Accepting_Appointments__c,
                Additional_Qualifier__c,
                Additional_Qualifier_c__c,
                Rater_Available__c,
                Appointment_Fees__c,
                Commission_Percent__c,
                Discounts__c,
                Promotions__c
            FROM Carrier_Attribute__c
            LIMIT 1
        ];

        Test.startTest();
        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = RI_CompanySearchTransformer.transformRecords(
            records
        );
        Test.stopTest();

        System.assertNotEquals(null, companies, 'Companies list should not be null');
        System.assertEquals(1, companies.size(), 'Should return one company');

        RI_CompanySearchDTOs.CompanySearchResponse company = companies[0];

        // Verify company basic fields
        System.assertEquals('Lemonade Insurance', company.companyName, 'Company name should match');
        System.assertEquals('Lemonade', company.companyShortName, 'Short name should match');
        System.assertEquals(
            'E&O insurance required. Background check needed.',
            company.appointmentRequirements,
            'Appointment requirements should match'
        );
        System.assertEquals(
            '2-3 weeks processing time',
            company.appointmentTimeline,
            'Appointment timeline should match'
        );
        System.assertEquals('A', company.demotechRating, 'Demotech rating should match');
        System.assertEquals('A+', company.amBestRating, 'AMBest rating should match');

        // Verify contact information
        System.assertNotEquals(null, company.contacts, 'Contacts should not be null');
        System.assertEquals('service@lemonade.com', company.contacts.service, 'Service contact should match');
        System.assertEquals('claims@lemonade.com', company.contacts.claims, 'Claims contact should match');
        System.assertEquals(
            'underwriting@lemonade.com',
            company.contacts.underwriting,
            'Underwriting contact should match'
        );
        System.assertEquals('555-1234', company.contacts.fax, 'Fax should match');

        // Verify addresses
        System.assertNotEquals(null, company.mailingAddress, 'Mailing address should not be null');
        System.assertNotEquals(null, company.overnightAddress, 'Overnight address should not be null');

        // Verify carrier attributes
        System.assertNotEquals(null, company.carrierAttributes, 'Carrier attributes should not be null');
        System.assertEquals(1, company.carrierAttributes.size(), 'Should have one carrier attribute');

        RI_CompanySearchDTOs.CarrierAttribute attr = company.carrierAttributes[0];
        System.assertEquals('Homeowners', attr.lobType, 'LOB type should match');
        System.assertEquals(1, attr.availableStates.size(), 'Should have one state');
        System.assertEquals('OH', attr.availableStates[0], 'State should be OH');
    }

    /**
     * @description Test transforming empty list
     */
    @IsTest
    static void testTransformRecordsEmptyList() {
        Test.startTest();
        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = RI_CompanySearchTransformer.transformRecords(
            new List<Carrier_Attribute__c>()
        );
        Test.stopTest();

        System.assertNotEquals(null, companies, 'Companies list should not be null');
        System.assertEquals(0, companies.size(), 'Empty input should return empty list');
    }

    /**
     * @description Test HTML parsing in Commission field with images
     */
    @IsTest
    static void testCommissionFieldHtmlParsing() {
        // Create carrier with HTML commission field
        Account carrier = RI_TestUtility.createCarrierAccount('Test Carrier');
        // Using a valid 1x1 transparent PNG in base64 format
        // This is a minimal valid PNG: iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==
        carrier.Commission_Percentage__c =
            '<p>Base commission: <b>12%</b></p>' +
            '<img src="https://example.com/image1.png" alt="Commission Chart" />' +
            '<p>Additional info</p>' +
            '<img src="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==" />';
        insert carrier;

        Carrier_Attribute__c attr = new Carrier_Attribute__c(
            Carrier__c = carrier.Id,
            Appointed_LOBs__c = 'Homeowners',
            State__c = 'CA'
        );
        insert attr;

        List<Carrier_Attribute__c> records = [
            SELECT
                Id,
                Carrier__c,
                Carrier__r.Name,
                Carrier__r.Carrier_Short_Name__c,
                Carrier__r.Carrier_Portal_URL__c,
                Carrier__r.VRNA__Company_Logo_URL__c,
                Carrier__r.Mailing_Address__c,
                Carrier__r.Mailing_Address_Overnight__c,
                Carrier__r.VRNA__NAIC__c,
                Carrier__r.NAIC_Group_Code__c,
                Carrier__r.VRNA__MGA_Broker_Checkbox__c,
                Carrier__r.Internal_Contact_Detail__c,
                Carrier__r.Commission_Percentage__c,
                Carrier__r.Appointment_Requirements__c,
                Carrier__r.Appointment_Timeline__c,
                Carrier__r.Quote_TAT__c,
                Carrier__r.Demotech_Rating__c,
                Carrier__r.AMBest_Rating__c,
                Carrier__r.Service__c,
                Carrier__r.Claims__c,
                Carrier__r.Underwriting__c,
                Carrier__r.Fax,
                Appointed_LOBs__c,
                Sub_LOBs__c,
                State__c,
                Accepting_Appointments__c,
                Additional_Qualifier__c,
                Additional_Qualifier_c__c,
                Rater_Available__c,
                Appointment_Fees__c,
                Commission_Percent__c,
                Discounts__c,
                Promotions__c
            FROM Carrier_Attribute__c
            WHERE Carrier__c = :carrier.Id
        ];

        Test.startTest();
        List<RI_CompanySearchDTOs.CompanySearchResponse> companies = RI_CompanySearchTransformer.transformRecords(
            records
        );
        Test.stopTest();

        System.assertEquals(1, companies.size(), 'Should return one company');

        RI_CompanySearchDTOs.CompanySearchResponse company = companies[0];

        // Verify plain text commission (HTML stripped)
        System.assertNotEquals(null, company.commissions, 'Plain text commission should not be null');
        System.assert(company.commissions.contains('Base commission'), 'Should contain commission text');
        System.assert(company.commissions.contains('12%'), 'Should contain percentage');
        System.assert(!company.commissions.contains('<'), 'Should not contain HTML tags');

        // Verify HTML is preserved
        System.assertNotEquals(null, company.commissionsHtml, 'HTML commission should not be null');
        System.assert(company.commissionsHtml.contains('<p>'), 'Should contain HTML tags');

        // Verify images are extracted
        System.assertNotEquals(null, company.commissionImages, 'Commission images should not be null');
        System.assert(company.commissionImages.size() >= 1, 'Should extract at least one image');

        // Find the URL image (Salesforce may strip base64 data URIs from Rich Text Area fields)
        String urlImage = null;
        String base64Image = null;
        for (String imgSrc : company.commissionImages) {
            if (imgSrc.startsWith('data:image/png;base64,')) {
                base64Image = imgSrc;
            } else if (imgSrc == 'https://example.com/image1.png') {
                urlImage = imgSrc;
            }
        }

        // URL image should always be found
        System.assertNotEquals(null, urlImage, 'Should find URL image');

        // Base64 image may be stripped by Salesforce for security reasons
        // If present, verify it has valid content
        if (base64Image != null) {
            System.assert(base64Image.length() > 50, 'Base64 image should have valid content');
        }
    }
}

@IsTest
private class RI_PolicyReadDTO_TEST {
    @TestSetup
    static void setup() {
        Account acct = new Account(
            Name = 'Pol Read DTO Test Acct',
            Legacy_AccountId__c = 'acc-pol-read-1',
            VRNA__First_Name__c = 'Read',
            VRNA__Last_Name__c = 'Test',
            VRNA__Email__c = 'pol-read@example.com',
            Phone = '5550005555'
        );
        insert acct;

        VRNA__Policy__c policy = new VRNA__Policy__c(
            VRNA__Account__c = acct.Id,
            Legacy_PolicyId__c = 'pol-read-1',
            // Legacy_AccountId__c is denormalized text on policy; set explicitly so the
            // read DTO can echo it (the production write path sets it the same way).
            Legacy_AccountId__c = 'acc-pol-read-1',
            Submission_Id__c = 'sub-read-1',
            VRNA__Status__c = 'Submission to Underwriters',
            VRNA__Policy_Number__c = 'PR-001',
            VRNA__Branch__c = 'Test Branch RDT',
            Old_Producer__c = 'Jane Doe',
            Policy_Details_JSON__c = '{"submittedBy":"alice","issuingCarrier":"Geico","accountManager":"Bob","priorExpiredPolicy":"PEP-1","supersededBy":"SUP-1","agencyCode":"AC-1","house":"true"}'
        );
        insert policy;

        // Agency_Meta__c whose Agency_Name__c matches the policy's VRNA__Branch__c
        Agency_Meta__c am = new Agency_Meta__c(
            Agency_Name__c = 'Test Branch RDT',
            Phone__c = '5551112222',
            Timing__c = '9-5 ET',
            Insured_Communication__c = true
        );
        insert am;
    }

    @IsTest
    static void fromRecordsProjectsAllNewFields() {
        VRNA__Policy__c p = [
            SELECT
                Id,
                Legacy_PolicyId__c,
                Legacy_AccountId__c,
                VRNA__Status__c,
                VRNA__Policy_Number__c,
                VRNA__Branch__c,
                Old_Producer__c,
                Submission_Id__c,
                Submission__c,
                Policy_Details_JSON__c,
                CreatedDate,
                LastModifiedDate,
                CreatedById,
                CreatedBy.Username,
                CreatedBy.Name,
                CreatedBy.Email,
                OwnerId,
                VRNA__Primary_Producer__c,
                Customer_Service_Representative__c,
                VRNA__Sub_Producer__c,
                VRNA__Billing_Company__c,
                VRNA__Account__c,
                VRNA__Policy_Type__c,
                VRNA__Department__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Date_First_Written__c,
                VRNA__Cancellation_Date__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Billing_Frequency__c,
                VRNA__Billing_Type__c,
                Payment_Type__c,
                Pay_Mode__c,
                Billed_Via_Broker__c,
                CCV_Policy__c,
                VRNA__Agency__c,
                VRNA__Policy_Issuing_State_picklist__c,
                Limit_Category__c,
                Risk_Address__c,
                Creation_Source__c
            FROM VRNA__Policy__c
            WHERE Legacy_PolicyId__c = 'pol-read-1'
            LIMIT 1
        ];
        Test.startTest();
        List<RI_PolicyReadDTO> dtos = RI_PolicyReadDTO.fromRecords(new List<VRNA__Policy__c>{ p });
        Test.stopTest();

        System.assertEquals(1, dtos.size());
        RI_PolicyReadDTO dto = dtos[0];
        System.assertEquals('pol-read-1', dto.policyId);
        System.assertEquals('acc-pol-read-1', dto.accountId);
        System.assertEquals('Test Branch RDT', dto.branch);
        System.assertEquals('Jane Doe', dto.oldProducer);

        // JSON-stashed fields
        System.assertEquals('alice', dto.submittedBy);
        System.assertEquals('Geico', dto.issuingCarrier);
        System.assertEquals('Bob', dto.accountManager);
        System.assertEquals('PEP-1', dto.priorExpiredPolicy);
        System.assertEquals('SUP-1', dto.supersededBy);
        System.assertEquals('AC-1', dto.agencyCode);
        System.assertEquals('true', dto.house);

        // Agency Meta lookup
        System.assertNotEquals(null, dto.agencyMeta, 'expected agencyMeta block');
        System.assertEquals('Test Branch RDT', dto.agencyMeta.agencyName);
        System.assertEquals('5551112222', dto.agencyMeta.phone);
        System.assertEquals('9-5 ET', dto.agencyMeta.timing);
        System.assertEquals(true, dto.agencyMeta.insuredCommunication);

        // CreatedBy is always User; should project
        System.assertNotEquals(null, dto.createdBy);
    }

    @IsTest
    static void fromRecordSingleArgPerformsItsOwnAgencyLookup() {
        VRNA__Policy__c p = [
            SELECT
                Id,
                Legacy_PolicyId__c,
                Legacy_AccountId__c,
                VRNA__Status__c,
                VRNA__Policy_Number__c,
                VRNA__Branch__c,
                Old_Producer__c,
                Submission_Id__c,
                Submission__c,
                Policy_Details_JSON__c,
                CreatedDate,
                LastModifiedDate,
                CreatedById,
                CreatedBy.Username,
                CreatedBy.Name,
                CreatedBy.Email,
                OwnerId,
                VRNA__Primary_Producer__c,
                Customer_Service_Representative__c,
                VRNA__Sub_Producer__c,
                VRNA__Billing_Company__c,
                VRNA__Account__c,
                VRNA__Policy_Type__c,
                VRNA__Department__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Date_First_Written__c,
                VRNA__Cancellation_Date__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Billing_Frequency__c,
                VRNA__Billing_Type__c,
                Payment_Type__c,
                Pay_Mode__c,
                Billed_Via_Broker__c,
                CCV_Policy__c,
                VRNA__Agency__c,
                VRNA__Policy_Issuing_State_picklist__c,
                Limit_Category__c,
                Risk_Address__c,
                Creation_Source__c
            FROM VRNA__Policy__c
            WHERE Legacy_PolicyId__c = 'pol-read-1'
            LIMIT 1
        ];
        RI_PolicyReadDTO dto = RI_PolicyReadDTO.fromRecord(p);
        System.assertEquals('pol-read-1', dto.policyId);
        System.assertNotEquals(null, dto.agencyMeta);
    }

    @IsTest
    static void blankJsonAndMissingAgencyMetaAreSafe() {
        // Insert a policy with no branch and no detail json — both projection
        // paths should silently yield null without throwing.
        Account a = [SELECT Id FROM Account WHERE Legacy_AccountId__c = 'acc-pol-read-1' LIMIT 1];
        VRNA__Policy__c p2 = new VRNA__Policy__c(
            VRNA__Account__c = a.Id,
            Legacy_PolicyId__c = 'pol-read-2',
            VRNA__Status__c = 'Submission to Underwriters'
        );
        insert p2;
        VRNA__Policy__c queried = [
            SELECT
                Id,
                Legacy_PolicyId__c,
                Legacy_AccountId__c,
                VRNA__Status__c,
                VRNA__Policy_Number__c,
                VRNA__Branch__c,
                Old_Producer__c,
                Submission_Id__c,
                Submission__c,
                Policy_Details_JSON__c,
                CreatedDate,
                LastModifiedDate,
                CreatedById,
                CreatedBy.Username,
                CreatedBy.Name,
                CreatedBy.Email,
                OwnerId,
                VRNA__Primary_Producer__c,
                Customer_Service_Representative__c,
                VRNA__Sub_Producer__c,
                VRNA__Billing_Company__c,
                VRNA__Account__c,
                VRNA__Policy_Type__c,
                VRNA__Department__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Date_First_Written__c,
                VRNA__Cancellation_Date__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Billing_Frequency__c,
                VRNA__Billing_Type__c,
                Payment_Type__c,
                Pay_Mode__c,
                Billed_Via_Broker__c,
                CCV_Policy__c,
                VRNA__Agency__c,
                VRNA__Policy_Issuing_State_picklist__c,
                Limit_Category__c,
                Risk_Address__c,
                Creation_Source__c
            FROM VRNA__Policy__c
            WHERE Id = :p2.Id
            LIMIT 1
        ];
        RI_PolicyReadDTO dto = RI_PolicyReadDTO.fromRecord(queried);
        System.assertEquals('pol-read-2', dto.policyId);
        System.assertEquals(null, dto.agencyMeta);
        System.assertEquals(null, dto.submittedBy);
        System.assertEquals(null, dto.issuingCarrier);
        System.assertEquals(null, dto.primaryProducer);
        System.assertEquals(null, dto.subProducer);
        System.assertEquals(null, dto.billingCompany);
    }

    @IsTest
    static void malformedDetailJsonIsSwallowed() {
        Account a = [SELECT Id FROM Account WHERE Legacy_AccountId__c = 'acc-pol-read-1' LIMIT 1];
        VRNA__Policy__c p3 = new VRNA__Policy__c(
            VRNA__Account__c = a.Id,
            Legacy_PolicyId__c = 'pol-read-3',
            VRNA__Status__c = 'Submission to Underwriters',
            Policy_Details_JSON__c = '{ this is not valid json'
        );
        insert p3;
        VRNA__Policy__c queried = [
            SELECT
                Id,
                Legacy_PolicyId__c,
                Legacy_AccountId__c,
                VRNA__Status__c,
                VRNA__Policy_Number__c,
                VRNA__Branch__c,
                Old_Producer__c,
                Submission_Id__c,
                Submission__c,
                Policy_Details_JSON__c,
                CreatedDate,
                LastModifiedDate,
                CreatedById,
                CreatedBy.Username,
                CreatedBy.Name,
                CreatedBy.Email,
                OwnerId,
                VRNA__Primary_Producer__c,
                Customer_Service_Representative__c,
                VRNA__Sub_Producer__c,
                VRNA__Billing_Company__c,
                VRNA__Account__c,
                VRNA__Policy_Type__c,
                VRNA__Department__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Date_First_Written__c,
                VRNA__Cancellation_Date__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Billing_Frequency__c,
                VRNA__Billing_Type__c,
                Payment_Type__c,
                Pay_Mode__c,
                Billed_Via_Broker__c,
                CCV_Policy__c,
                VRNA__Agency__c,
                VRNA__Policy_Issuing_State_picklist__c,
                Limit_Category__c,
                Risk_Address__c,
                Creation_Source__c
            FROM VRNA__Policy__c
            WHERE Id = :p3.Id
            LIMIT 1
        ];
        RI_PolicyReadDTO dto = RI_PolicyReadDTO.fromRecord(queried);
        System.assertEquals('pol-read-3', dto.policyId);
        // The malformed JSON should NOT cause an exception; submittedBy etc. just stay null.
        System.assertEquals(null, dto.submittedBy);
    }
}

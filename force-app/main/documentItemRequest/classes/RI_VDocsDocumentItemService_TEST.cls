/**
 * @description       : Test class for RI_VDocsDocumentItemService
 * @author            : Auto
 * @last modified on  : 2025-01-16
 */
@isTest
private class RI_VDocsDocumentItemService_TEST {
    @testSetup
    static void setupTestData() {
        // Create custom settings
        Renegade_Org_Settings__c orgSettings = new Renegade_Org_Settings__c(
            Renegade_Base_URL__c = 'https://test.example.com'
        );
        insert orgSettings;

        // Create Synergy credentials
        RI_Synergy_Creds__c synergyCreds = new RI_Synergy_Creds__c(
            username__c = 'testuser',
            password__c = 'testpass',
            url__c = 'https://test.example.com/auth'
        );
        insert synergyCreds;

        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.VRNA__Email__c = 'test@example.com';
        insert testAccount;

        // Create test policy
        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        testPolicy.VRNA__Department__c = 'Personal';
        testPolicy.VRNA__Policy_Type__c = 'Homeowners';
        insert testPolicy;

        // Create Document_Mapper__c records for test gen codes
        List<Document_Mapper__c> mappers = new List<Document_Mapper__c>{
            new Document_Mapper__c(
                Document_Label__c = 'Signed Application',
                VDocs_GenCode__c = 'SIGNAPP',
                Description__c = 'Signed Application Document',
                Agent_Document_Label__c = 'Signed App (Agent)',
                Customer_Document_Label__c = 'Signed App (Customer)',
                Is_Required__c = true,
                Customer_Facing__c = true,
                Esign_Requested__c = true
            ),
            new Document_Mapper__c(
                Document_Label__c = 'Proof of Prior',
                VDocs_GenCode__c = 'AUTOPOP',
                Description__c = 'Proof of Prior Document',
                Agent_Document_Label__c = 'Proof of Prior',
                Customer_Document_Label__c = 'Proof of Prior',
                Is_Required__c = false,
                Customer_Facing__c = true,
                Esign_Requested__c = false
            ),
            new Document_Mapper__c(
                Document_Label__c = 'Carrier Requested Photos',
                VDocs_GenCode__c = 'PHOTO',
                Description__c = 'Carrier Requested Photos',
                Is_Required__c = false,
                Customer_Facing__c = true,
                Esign_Requested__c = false
            ),
            new Document_Mapper__c(
                Document_Label__c = 'Other Document',
                VDocs_GenCode__c = 'OTH',
                Description__c = 'Other Document',
                Is_Required__c = false,
                Customer_Facing__c = false,
                Esign_Requested__c = false
            )
        };
        insert mappers;
    }

    /**
     * @description Helper method to create mock HTTP responses for VDocs API
     *              Handles both token and search endpoints
     */
    private static void setVDocsApiMock(String searchResponseBody) {
        // Mock both token and search endpoints
        Map<String, String> urlResponses = new Map<String, String>{
            'https://test.example.com/auth' => '{"accessToken": "test-token-123", "accessUrl": "https://test.example.com"}',
            'https://test.example.com/synergy/api/v1/vdocs/file/search' => searchResponseBody
        };

        Test.setMock(HttpCalloutMock.class, new RI_SynergyHttpServiceMock_TEST(200, 'OK', urlResponses));
    }

    /**
     * @description Test when document items already exist - should still fetch from vdocs but return empty if no new docs
     */
    @isTest
    static void testDocumentItemsAlreadyExist() {
        // Given
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create existing document item
        Document_Item__c existingItem = new Document_Item__c(
            Parent_Record_Id__c = String.valueOf(policy.Id),
            Parent_Object_Type__c = 'Policy',
            Document_Type__c = 'Test Document',
            Status__c = 'Pending',
            Source__c = 'Manual',
            VDocs_Document_ID__c = 'VDOC-EXISTING-001'
        );
        insert existingItem;

        // Mock empty VDocs response (no new documents)
        String emptyResponse = '{"documents": []}';
        setVDocsApiMock(emptyResponse);

        // When
        Test.startTest();
        List<Document_Item__c> result = RI_VDocsDocumentItemService.fetchAndCreateDocumentItemsFromVdocs(
            policy.Id,
            'Policy'
        );
        Test.stopTest();

        // Then
        System.assertEquals(0, result.size(), 'Should return empty list when no new documents in vdocs');
    }

    /**
     * @description Test when no documents found in vdocs
     */
    @isTest
    static void testNoDocumentsFoundInVdocs() {
        // Given
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Mock empty response from VDocs API
        String emptyResponse = '[]';
        setVDocsApiMock(emptyResponse);

        // When
        Test.startTest();
        List<Document_Item__c> result = RI_VDocsDocumentItemService.fetchAndCreateDocumentItemsFromVdocs(
            policy.Id,
            'Policy'
        );
        Test.stopTest();

        // Then
        System.assertEquals(0, result.size(), 'Should return empty list when no documents found');
    }

    /**
     * @description Test successful creation of document items from vdocs for Policy
     */
    @isTest
    static void testCreateDocumentItemsFromVdocsForPolicy() {
        // Given
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Mock VDocs API response with documents
        // Note: first record's addWho uses the composite 'Name | YYYY-MM-DD' format
        // the upload side emits so we can parse Prior_Upload_Date__c off it.
        List<RI_SynergyDocumentSearchResponseDto> mockDocuments = new List<RI_SynergyDocumentSearchResponseDto>{
            new RI_SynergyDocumentSearchResponseDto(
                'test1.pdf',
                'Test Document 1',
                'Test User | 2022-05-26',
                '2024-01-15',
                'Test Notes 1',
                'VDOCS001'
            ),
            new RI_SynergyDocumentSearchResponseDto(
                'test2.pdf',
                'Test Document 2',
                'Test User',
                '2024-01-16',
                'Test Notes 2',
                'VDOCS002'
            )
        };

        // Set docType (gen code) for each document
        mockDocuments[0].docType = 'SIGNAPP';
        mockDocuments[1].docType = 'AUTOPOP';

        String responseBody = JSON.serialize(mockDocuments);
        setVDocsApiMock(responseBody);

        // Mock gen code cache
        Map<String, String> genCodeMap = new Map<String, String>{
            'SIGNAPP' => 'Signed Application',
            'AUTOPOP' => 'Proof of Prior',
            'OTH' => 'Other Document'
        };
        Cache.OrgPartition orgPart = new Cache.OrgPartition('local.vdocsdocumentoptions');
        if (orgPart != null) {
            orgPart.put('codes', genCodeMap);
        }

        // When
        Test.startTest();
        List<Document_Item__c> result = RI_VDocsDocumentItemService.fetchAndCreateDocumentItemsFromVdocs(
            policy.Id,
            'Policy'
        );
        Test.stopTest();

        // Then
        System.assertEquals(2, result.size(), 'Should create 2 document items');

        // Query created items with mapper ID field (if it exists)
        List<Document_Item__c> createdItems = [
            SELECT
                Id,
                Parent_Object_Type__c,
                VDocs_Document_ID__c,
                Uploaded_File_Name__c,
                VDocs_GenCode__c,
                Document_Type__c,
                Status__c,
                Source__c,
                Agent_Document_Label__c,
                Customer_Document_Label__c,
                Is_Required__c,
                Is_Internal__c,
                Needs_ESign__c,
                Prior_Upload_Date__c
            FROM Document_Item__c
            WHERE Id IN :result
            ORDER BY VDocs_Document_ID__c
        ];

        // Get mapper IDs for verification
        Document_Mapper__c signappMapper = [
            SELECT Id
            FROM Document_Mapper__c
            WHERE VDocs_GenCode__c = 'SIGNAPP'
            LIMIT 1
        ];
        Document_Mapper__c autopopMapper = [
            SELECT Id
            FROM Document_Mapper__c
            WHERE VDocs_GenCode__c = 'AUTOPOP'
            LIMIT 1
        ];

        // Verify first document item
        Document_Item__c item1 = createdItems[0];
        System.assertEquals('Policy', item1.Parent_Object_Type__c, 'Parent type should be Policy');
        System.assertEquals('VDOCS001', item1.VDocs_Document_ID__c, 'VDocs doc ID should match');
        System.assertEquals('test1.pdf', item1.Uploaded_File_Name__c, 'File name should match');
        System.assertEquals('SIGNAPP', item1.VDocs_GenCode__c, 'Gen code should match');
        System.assertEquals('Signed Application', item1.Document_Type__c, 'Document type should be from mapper');
        System.assertEquals('Uploaded', item1.Status__c, 'Status should be Uploaded');
        System.assertEquals('VDocs Import', item1.Source__c, 'Source should be VDocs Import');
        // Verify mapper properties were applied
        System.assertEquals('Signed App (Agent)', item1.Agent_Document_Label__c, 'Agent label should be from mapper');
        System.assertEquals(
            'Signed App (Customer)',
            item1.Customer_Document_Label__c,
            'Customer label should be from mapper'
        );
        System.assertEquals(true, item1.Is_Required__c, 'Is_Required should be from mapper');
        System.assertEquals(true, item1.Needs_ESign__c, 'Needs_ESign should be from mapper');
        System.assertEquals(
            Date.newInstance(2022, 5, 26),
            item1.Prior_Upload_Date__c,
            'Prior upload date should be parsed from composite addWho'
        );

        // Verify second document item
        Document_Item__c item2 = createdItems[1];
        System.assertEquals('VDOCS002', item2.VDocs_Document_ID__c, 'VDocs doc ID should match');
        System.assertEquals(
            null,
            item2.Prior_Upload_Date__c,
            'Prior upload date should be null when addWho has no composite suffix'
        );
        System.assertEquals('AUTOPOP', item2.VDocs_GenCode__c, 'Gen code should match');
        System.assertEquals('Proof of Prior', item2.Document_Type__c, 'Document type should be from mapper');
        System.assertEquals('Proof of Prior', item2.Agent_Document_Label__c, 'Agent label should be from mapper');
    }

    /**
     * @description Test successful creation of document items from vdocs for Account
     */
    @isTest
    static void testCreateDocumentItemsFromVdocsForAccount() {
        // Given
        Account account = [SELECT Id FROM Account LIMIT 1];

        // Mock VDocs API response
        List<RI_SynergyDocumentSearchResponseDto> mockDocuments = new List<RI_SynergyDocumentSearchResponseDto>{
            new RI_SynergyDocumentSearchResponseDto(
                'account-doc.pdf',
                'Account Document',
                'Test User',
                '2024-01-15',
                'Account Notes',
                'VDOCS003'
            )
        };
        mockDocuments[0].docType = 'PHOTO';

        String responseBody = JSON.serialize(mockDocuments);
        setVDocsApiMock(responseBody);

        // Mock gen code cache
        Map<String, String> genCodeMap = new Map<String, String>{ 'PHOTO' => 'Carrier Requested Photos' };
        Cache.OrgPartition orgPart = new Cache.OrgPartition('local.vdocsdocumentoptions');
        if (orgPart != null) {
            orgPart.put('codes', genCodeMap);
        }

        // When
        Test.startTest();
        List<Document_Item__c> result = RI_VDocsDocumentItemService.fetchAndCreateDocumentItemsFromVdocs(
            account.Id,
            'Account'
        );
        Test.stopTest();

        // Then
        System.assertEquals(1, result.size(), 'Should create 1 document item');

        // Query created item to verify mapper properties
        Document_Item__c createdItem = [
            SELECT
                Id,
                Parent_Object_Type__c,
                VDocs_Document_ID__c,
                VDocs_GenCode__c,
                Document_Type__c,
                Agent_Document_Label__c
            FROM Document_Item__c
            WHERE Id = :result[0].Id
        ];

        System.assertEquals('Account', createdItem.Parent_Object_Type__c, 'Parent type should be Account');
        System.assertEquals('VDOCS003', createdItem.VDocs_Document_ID__c, 'VDocs doc ID should match');
        System.assertEquals('PHOTO', createdItem.VDocs_GenCode__c, 'Gen code should match');
        System.assertEquals(
            'Carrier Requested Photos',
            createdItem.Document_Type__c,
            'Document type should be from mapper'
        );
    }

    /**
     * @description Test fallback to description/fileName when gen code not in cache
     */
    @isTest
    static void testFallbackToDescriptionWhenGenCodeNotFound() {
        // Given
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Mock VDocs API response with unknown gen code
        List<RI_SynergyDocumentSearchResponseDto> mockDocuments = new List<RI_SynergyDocumentSearchResponseDto>{
            new RI_SynergyDocumentSearchResponseDto(
                'unknown.pdf',
                'Unknown Document Description',
                'Test User',
                '2024-01-15',
                'Notes',
                'VDOCS004'
            )
        };
        mockDocuments[0].docType = 'UNKNOWN'; // Not in cache

        String responseBody = JSON.serialize(mockDocuments);
        setVDocsApiMock(responseBody);

        // Mock empty gen code cache
        Map<String, String> genCodeMap = new Map<String, String>();
        Cache.OrgPartition orgPart = new Cache.OrgPartition('local.vdocsdocumentoptions');
        if (orgPart != null) {
            orgPart.put('codes', genCodeMap);
        }

        // When
        Test.startTest();
        List<Document_Item__c> result = RI_VDocsDocumentItemService.fetchAndCreateDocumentItemsFromVdocs(
            policy.Id,
            'Policy'
        );
        Test.stopTest();

        // Then
        System.assertEquals(1, result.size(), 'Should create 1 document item');
        System.assertEquals(
            'Unknown Document Description',
            result[0].Document_Type__c,
            'Document type should fallback to description'
        );
    }

    /**
     * @description Test fallback to fileName when description is blank
     */
    @isTest
    static void testFallbackToFileNameWhenDescriptionBlank() {
        // Given
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Mock VDocs API response with blank description
        List<RI_SynergyDocumentSearchResponseDto> mockDocuments = new List<RI_SynergyDocumentSearchResponseDto>{
            new RI_SynergyDocumentSearchResponseDto(
                'filename-only.pdf',
                null, // Blank description
                'Test User',
                '2024-01-15',
                'Notes',
                'VDOCS005'
            )
        };
        mockDocuments[0].docType = 'UNKNOWN';

        String responseBody = JSON.serialize(mockDocuments);
        setVDocsApiMock(responseBody);

        // Mock empty gen code cache
        Map<String, String> genCodeMap = new Map<String, String>();
        Cache.OrgPartition orgPart = new Cache.OrgPartition('local.vdocsdocumentoptions');
        if (orgPart != null) {
            orgPart.put('codes', genCodeMap);
        }

        // When
        Test.startTest();
        List<Document_Item__c> result = RI_VDocsDocumentItemService.fetchAndCreateDocumentItemsFromVdocs(
            policy.Id,
            'Policy'
        );
        Test.stopTest();

        // Then
        System.assertEquals(1, result.size(), 'Should create 1 document item');
        System.assertEquals(
            'filename-only.pdf',
            result[0].Document_Type__c,
            'Document type should fallback to fileName'
        );
    }

    /**
     * @description Test default gen code 'OTH' when docType is blank
     */
    @isTest
    static void testDefaultGenCodeOTH() {
        // Given
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Mock VDocs API response with blank docType
        List<RI_SynergyDocumentSearchResponseDto> mockDocuments = new List<RI_SynergyDocumentSearchResponseDto>{
            new RI_SynergyDocumentSearchResponseDto(
                'test.pdf',
                'Test Document',
                'Test User',
                '2024-01-15',
                'Notes',
                'VDOCS006'
            )
        };
        mockDocuments[0].docType = null; // Blank docType

        String responseBody = JSON.serialize(mockDocuments);
        setVDocsApiMock(responseBody);

        // Mock gen code cache with OTH
        Map<String, String> genCodeMap = new Map<String, String>{ 'OTH' => 'Other Document' };
        Cache.OrgPartition orgPart = new Cache.OrgPartition('local.vdocsdocumentoptions');
        if (orgPart != null) {
            orgPart.put('codes', genCodeMap);
        }

        // When
        Test.startTest();
        List<Document_Item__c> result = RI_VDocsDocumentItemService.fetchAndCreateDocumentItemsFromVdocs(
            policy.Id,
            'Policy'
        );
        Test.stopTest();

        // Then
        System.assertEquals(1, result.size(), 'Should create 1 document item');

        // Query created item to verify mapper properties
        Document_Item__c createdItem = [
            SELECT Id, VDocs_GenCode__c, Document_Type__c, Agent_Document_Label__c, Customer_Document_Label__c
            FROM Document_Item__c
            WHERE Id = :result[0].Id
        ];

        System.assertEquals('OTH', createdItem.VDocs_GenCode__c, 'Gen code should default to OTH');
        System.assertEquals('Other Document', createdItem.Document_Type__c, 'Document type should be from OTH mapper');
        System.assertEquals('Other Document', createdItem.Agent_Document_Label__c, 'Agent label should be from mapper');
    }

    /**
     * @description Test date parsing from vdocs format
     */
    @isTest
    static void testDateParsing() {
        // Given
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Mock VDocs API response with date
        List<RI_SynergyDocumentSearchResponseDto> mockDocuments = new List<RI_SynergyDocumentSearchResponseDto>{
            new RI_SynergyDocumentSearchResponseDto(
                'test.pdf',
                'Test Document',
                'Test User',
                '2024-01-15', // ISO date format
                'Notes',
                'VDOCS007'
            )
        };
        mockDocuments[0].docType = 'SIGNAPP';

        String responseBody = JSON.serialize(mockDocuments);
        setVDocsApiMock(responseBody);

        // Mock gen code cache
        Map<String, String> genCodeMap = new Map<String, String>{ 'SIGNAPP' => 'Signed Application' };
        Cache.OrgPartition orgPart = new Cache.OrgPartition('local.vdocsdocumentoptions');
        if (orgPart != null) {
            orgPart.put('codes', genCodeMap);
        }

        // When
        Test.startTest();
        List<Document_Item__c> result = RI_VDocsDocumentItemService.fetchAndCreateDocumentItemsFromVdocs(
            policy.Id,
            'Policy'
        );
        Test.stopTest();

        // Then
        System.assertEquals(1, result.size(), 'Should create 1 document item');
        System.assertEquals(
            Date.valueOf('2024-01-15'),
            result[0].Upload_Date__c,
            'Upload date should be parsed correctly'
        );
    }
}

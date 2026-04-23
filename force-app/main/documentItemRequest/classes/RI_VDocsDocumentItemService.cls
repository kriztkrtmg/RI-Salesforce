/**
 * @description Service class for syncing VDocs documents to Document_Item__c records
 * @author Auto-generated
 * @group Document Management
 */
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
public without sharing class RI_VDocsDocumentItemService {
    /**
     * @description Fetch documents from vdocs and create document items for documents that don't already exist
     * @param parentId ID of the parent record
     * @param parentType Type of parent ('Policy', 'Account', or 'Submission')
     * @return List of created Document_Item__c records
     */
    public static List<Document_Item__c> fetchAndCreateDocumentItemsFromVdocs(Id parentId, String parentType) {
        try {
            // Always fetch from VDocs, regardless of whether items exist
            // Build search request based on parent type
            RI_VDocSearchRequestDto searchRequest = buildVdocsSearchRequest(parentId, parentType);

            // Search for documents in vdocs
            List<RI_SynergyDocumentSearchResponseDto> vdocsDocuments = RI_VDocAPIService.searchDocuments(searchRequest);

            if (vdocsDocuments == null || vdocsDocuments.isEmpty()) {
                Logger.debug('@@No documents found in vdocs for parent: ' + parentId);
                Logger.saveLog();
                return new List<Document_Item__c>();
            }

            // Get existing vdocs doc IDs to avoid duplicates
            // Only create items for documents that don't have a matching VDocs_Document_ID__c
            Set<String> existingDocIds = getExistingVdocsDocIds(parentId, parentType);

            // Create document items from vdocs documents (only for documents not already in system)
            List<Document_Item__c> itemsToInsert = createDocumentItemsFromVdocs(
                vdocsDocuments,
                parentId,
                parentType,
                existingDocIds
            );

            if (!itemsToInsert.isEmpty()) {
                insert itemsToInsert;
                Logger.info(
                    '@@Created ' +
                        itemsToInsert.size() +
                        ' new document items from vdocs (skipped ' +
                        existingDocIds.size() +
                        ' existing)'
                );
            } else {
                Logger.debug('@@All vdocs documents already have corresponding document items');
            }

            Logger.saveLog();
            return itemsToInsert;
        } catch (Exception e) {
            Logger.error('@@Error fetching and creating document items from vdocs: ' + e.getMessage());
            Logger.error('@@Stack trace: ' + e.getStackTraceString());
            Logger.saveLog();
            throw new AuraHandledException('Failed to fetch and create document items from vdocs: ' + e.getMessage());
        }
    }

    /**
     * @description Build vdocs search request based on parent type
     * @param parentId ID of the parent record
     * @param parentType Type of parent ('Policy', 'Account', or 'Submission')
     * @return RI_VDocSearchRequestDto search request
     */
    private static RI_VDocSearchRequestDto buildVdocsSearchRequest(Id parentId, String parentType) {
        RI_VDocSearchRequestDto.Builder searchBuilder = new RI_VDocSearchRequestDto.Builder();

        if (parentType == 'Policy') {
            buildPolicySearchRequest(searchBuilder, parentId);
        } else if (parentType == 'Account') {
            buildAccountSearchRequest(searchBuilder, parentId);
        } else if (parentType == 'Submission') {
            buildSubmissionSearchRequest(searchBuilder, parentId);
        }

        return searchBuilder.build();
    }

    /**
     * @description Build search request for Policy parent type
     * @param searchBuilder Builder instance
     * @param parentId Policy ID
     */
    private static void buildPolicySearchRequest(RI_VDocSearchRequestDto.Builder searchBuilder, Id parentId) {
        String policyId = String.valueOf(parentId);
        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE Id = :parentId
            LIMIT 1
        ];

        if (policy.VRNA__Account__c != null) {
            String accountId = String.valueOf(policy.VRNA__Account__c);
            searchBuilder.withData1(accountId);
        }
        searchBuilder.withData2(policyId);
    }

    /**
     * @description Build search request for Account parent type
     * @param searchBuilder Builder instance
     * @param parentId Account ID
     */
    private static void buildAccountSearchRequest(RI_VDocSearchRequestDto.Builder searchBuilder, Id parentId) {
        String accountId = String.valueOf(parentId);
        searchBuilder.withData1(accountId);
    }

    /**
     * @description Build search request for Submission parent type
     * @param searchBuilder Builder instance
     * @param parentId Submission ID
     */
    private static void buildSubmissionSearchRequest(RI_VDocSearchRequestDto.Builder searchBuilder, Id parentId) {
        // For Submission, use data11 field
        searchBuilder.withData11(String.valueOf(parentId));
    }

    /**
     * @description Get existing vdocs document IDs to avoid duplicates
     * @param parentId ID of the parent record
     * @param parentType Type of parent
     * @return Set of existing vdocs document IDs
     */
    private static Set<String> getExistingVdocsDocIds(Id parentId, String parentType) {
        Set<String> existingDocIds = new Set<String>();

        List<Document_Item__c> existingByDocId = [
            SELECT VDocs_Document_ID__c
            FROM Document_Item__c
            WHERE
                Parent_Record_Id__c = :String.valueOf(parentId)
                AND Parent_Object_Type__c = :parentType
                AND VDocs_Document_ID__c != NULL
        ];

        for (Document_Item__c item : existingByDocId) {
            existingDocIds.add(item.VDocs_Document_ID__c);
        }

        return existingDocIds;
    }

    /**
     * @description Create document items from vdocs documents
     * @param vdocsDocuments List of vdocs documents
     * @param parentId ID of the parent record
     * @param parentType Type of parent
     * @param existingDocIds Set of existing vdocs doc IDs to skip
     * @return List of Document_Item__c records to insert
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static List<Document_Item__c> createDocumentItemsFromVdocs(
        List<RI_SynergyDocumentSearchResponseDto> vdocsDocuments,
        Id parentId,
        String parentType,
        Set<String> existingDocIds
    ) {
        List<Document_Item__c> itemsToInsert = new List<Document_Item__c>();

        // Collect all gen codes to query mappers in bulk
        Set<String> genCodes = new Set<String>();
        for (RI_SynergyDocumentSearchResponseDto vdoc : vdocsDocuments) {
            if (!existingDocIds.contains(vdoc.docId)) {
                String genCode = String.isNotBlank(vdoc.docType) ? vdoc.docType : 'OTH';
                genCodes.add(genCode);
            }
        }

        // Query Document_Mapper__c records by gen code
        Map<String, Document_Mapper__c> mapperByGenCode = RI_DocumentMapperService.getMappersByGenCode(genCodes);

        for (RI_SynergyDocumentSearchResponseDto vdoc : vdocsDocuments) {
            // Skip if document item already exists for this vdocs doc ID
            if (existingDocIds.contains(vdoc.docId)) {
                continue;
            }

            String genCode = String.isNotBlank(vdoc.docType) ? vdoc.docType : 'OTH';
            Document_Mapper__c mapper = mapperByGenCode.get(genCode);

            // Get fallback document type
            String fallbackDocType = getDocumentTypeFromVdoc(vdoc);

            Document_Item__c item = createDocumentItemFromVdoc(vdoc, parentId, parentType);

            // Apply mapper properties to document item
            RI_DocumentMapperService.applyMapperToDocumentItem(item, mapper, fallbackDocType);

            itemsToInsert.add(item);
        }

        return itemsToInsert;
    }

    /**
     * @description Create a single document item from a vdocs document
     * @param vdoc VDocs document response
     * @param parentId ID of the parent record
     * @param parentType Type of parent
     * @return Document_Item__c record (mapper properties should be applied separately)
     */
    private static Document_Item__c createDocumentItemFromVdoc(
        RI_SynergyDocumentSearchResponseDto vdoc,
        Id parentId,
        String parentType
    ) {
        Document_Item__c item = new Document_Item__c();

        // Set parent fields
        item.Parent_Record_Id__c = String.valueOf(parentId);
        item.Parent_Object_Type__c = parentType;

        // Set vdocs fields
        item.VDocs_Document_ID__c = vdoc.docId;
        item.Uploaded_File_Name__c = vdoc.fileName;
        item.Upload_Date__c = parseUploadDate(vdoc.addDate);
        item.Prior_Upload_Date__c = parsePriorUploadDate(vdoc.addWho);

        // Set status and source
        item.Status__c = 'Uploaded';
        item.Source__c = 'VDocs Import';

        // Set gen code
        item.VDocs_GenCode__c = String.isNotBlank(vdoc.docType) ? vdoc.docType : 'OTH';

        // Set description and notes (will be overridden by mapper if found)
        item.Document_Description__c = vdoc.description;
        item.Notes__c = vdoc.notes;

        return item;
    }

    /**
     * @description Parse the prior upload date encoded in the vdocs addWho field.
     *              Upstream sends the composite 'Display Name | YYYY-MM-DD'.
     * @param addWho Raw addWho string from vdocs
     * @return Date or null if not present / unparseable
     */
    private static Date parsePriorUploadDate(String addWho) {
        if (String.isBlank(addWho) || !addWho.contains('|')) {
            return null;
        }
        String candidate = addWho.substringAfterLast('|').trim();
        if (String.isBlank(candidate)) {
            return null;
        }
        try {
            return Date.valueOf(candidate);
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Parse upload date from vdocs format
     * @param addDate Date string from vdocs
     * @return Date object
     */
    private static Date parseUploadDate(String addDate) {
        if (String.isBlank(addDate)) {
            return Date.today();
        }

        try {
            // Try parsing as ISO date string or other common formats
            String dateStr = addDate.contains(' ') ? addDate.split(' ')[0] : addDate;
            return Date.valueOf(dateStr);
        } catch (Exception e) {
            // If parsing fails, use today's date
            return Date.today();
        }
    }

    /**
     * @description Get document type from vdocs document based on gen code
     * @param vdoc VDocs document response
     * @return Document type string (label from gen code map)
     */
    private static String getDocumentTypeFromVdoc(RI_SynergyDocumentSearchResponseDto vdoc) {
        // Get gen code from vdoc (docType field contains the gen code)
        String genCode = String.isNotBlank(vdoc.docType) ? vdoc.docType : 'OTH';

        // Get gen code map from cache
        Map<String, String> genCodeMap = RI_VDocAPIService.getDocumentTypeOptionsFromCache();

        // Look up the label for this gen code
        if (genCodeMap != null && genCodeMap.containsKey(genCode)) {
            String label = genCodeMap.get(genCode);
            if (String.isNotBlank(label)) {
                return label;
            }
        }

        // Fallback: use description or file name if gen code not found or label is blank
        String docType = String.isNotBlank(vdoc.description) ? vdoc.description : vdoc.fileName;
        if (String.isBlank(docType)) {
            docType = 'Document';
        }
        return docType;
    }
}

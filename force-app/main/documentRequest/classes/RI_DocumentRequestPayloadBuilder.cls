/**
 * @description Service class for building API payloads for document request callouts.
 * Extracted from RI_Document_Request to reduce cyclomatic complexity and improve maintainability.
 * @author Sumee
 * @date 2025-08-25
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_DocumentRequestPayloadBuilder {
    private static final String OTHER_DOCUMENT_TYPE = 'OTHER';
    private static final String ANY_DOCUMENT_TYPE = 'ANY';
    private static final String PARENT_TYPE = 'OPPORTUNITY';

    /**
     * @description Build document request payload to be sent to external API
     * @param docRequest The document request record
     * @param user The user record
     * @param associatedAccount The associated account record
     * @param clientRepresentativeInfo client representative information for UW submissions
     * @return RI_DocumentRequestPayload The complete payload for API callout
     */
    public static RI_DocumentRequestPayload buildRequestPayloadForCallout(
        Document_Request__c docRequest,
        User user,
        Account associatedAccount,
        Map<String, String> clientRepresentativeInfo
    ) {
        List<RI_DocumentRequestPayload.Documents> listOfDocuments = new List<RI_DocumentRequestPayload.Documents>();

        // Process document types
        if (String.isNotBlank(docRequest.Document_Types__c)) {
            List<RI_DocumentRequestPayload.Values> listOfValuesForAnyType = getListOfValuesForAnyType(docRequest);
            if (!listOfValuesForAnyType.isEmpty()) {
                RI_DocumentRequestPayload.Documents documents = getDocuments(ANY_DOCUMENT_TYPE, listOfValuesForAnyType);
                listOfDocuments.add(documents);
            }
        }

        // Process other documents
        if (String.isNotBlank(docRequest.Other_Documents__c)) {
            List<RI_DocumentRequestPayload.Values> listOfValuesForOtherType = getListOfValuesForOtherType(docRequest);
            if (!listOfValuesForOtherType.isEmpty()) {
                RI_DocumentRequestPayload.Documents documents = getDocuments(
                    OTHER_DOCUMENT_TYPE,
                    listOfValuesForOtherType
                );
                listOfDocuments.add(documents);
            }
        }

        List<RI_DocumentRequestPayload.DocumentTypes> listOfDocumentTypes = new List<RI_DocumentRequestPayload.DocumentTypes>();
        listOfDocumentTypes.add(getDocumentTypesForPayload(docRequest.Product_Type__c.toUpperCase(), listOfDocuments));

        RI_DocumentRequestPayload docRequestWrapper = new RI_DocumentRequestPayload();
        docRequestWrapper.type = docRequest.Type__c.toUpperCase();
        docRequestWrapper.agent = getAgent(user);
        docRequestWrapper.documentTypes = listOfDocumentTypes;
        docRequestWrapper.contact = getContact(docRequest, associatedAccount, clientRepresentativeInfo);
        docRequestWrapper.parentId = docRequest.Policy__c;
        docRequestWrapper.parentType = PARENT_TYPE;
        docRequestWrapper.documentRequestId = docRequest.Id;

        return docRequestWrapper;
    }

    /**
     * @description Creates document types payload for API callout
     * @param productType The product type for the document request
     * @param documents List of document payload objects
     * @return RI_DocumentRequestPayload.DocumentTypes The document types payload
     */
    private static RI_DocumentRequestPayload.DocumentTypes getDocumentTypesForPayload(
        String productType,
        List<RI_DocumentRequestPayload.Documents> documents
    ) {
        RI_DocumentRequestPayload.DocumentTypes documentTypes = new RI_DocumentRequestPayload.DocumentTypes();
        documentTypes.productType = productType;
        documentTypes.documents = documents;
        return documentTypes;
    }

    /**
     * @description Creates documents payload for API callout
     * @param type The type of documents
     * @param values List of document values
     * @return RI_DocumentRequestPayload.Documents The documents payload
     */
    private static RI_DocumentRequestPayload.Documents getDocuments(
        String type,
        List<RI_DocumentRequestPayload.Values> values
    ) {
        RI_DocumentRequestPayload.Documents documents = new RI_DocumentRequestPayload.Documents();
        documents.type = type;
        documents.values = values;
        return documents;
    }

    /**
     * @description Creates values payload for API callout
     * @param label The label for the document
     * @param code The code for the document
     * @param genCode The generation code
     * @param description The description of the document
     * @return RI_DocumentRequestPayload.Values The values payload
     */
    private static RI_DocumentRequestPayload.Values getValues(
        String label,
        String code,
        String genCode,
        String description
    ) {
        RI_DocumentRequestPayload.Values values = new RI_DocumentRequestPayload.Values();
        values.label = label;
        values.code = code;
        values.genCode = genCode;
        values.description = description;
        return values;
    }

    /**
     * @description Create agent for Document request payload
     * @param user The user record to create agent payload from
     * @return RI_DocumentRequestPayload.Agent The agent payload
     */
    private static RI_DocumentRequestPayload.Agent getAgent(User user) {
        RI_DocumentRequestPayload.Agent agent = new RI_DocumentRequestPayload.Agent();
        agent.firstName = user.FirstName;
        agent.lastName = user.LastName;
        agent.email = user.Email;
        agent.phoneNumber = user.Phone;
        agent.avatar = String.isNotBlank(user.MediumPhotoUrl) ? user.MediumPhotoUrl : '';
        return agent;
    }

    /**
     * @description Create contact for Document request payload
     * @param docRequest The document request record
     * @param sourceAccount The account record to create contact payload from
     * @param clientRepresentativeInfo Optional client representative information for UW submissions
     * @return RI_DocumentRequestPayload.Contact The contact payload
     */
    private static RI_DocumentRequestPayload.Contact getContact(
        Document_Request__c docRequest,
        Account sourceAccount,
        Map<String, String> clientRepresentativeInfo
    ) {
        RI_DocumentRequestPayload.Contact contact = new RI_DocumentRequestPayload.Contact();

        // For underwriting submissions, use client representative info if available
        if (
            docRequest.Created_From_Underwriting_Submission__c == true &&
            clientRepresentativeInfo != null &&
            clientRepresentativeInfo.containsKey('email') &&
            String.isNotBlank(clientRepresentativeInfo.get('email'))
        ) {
            contact.firstName = clientRepresentativeInfo.get('firstName');
            contact.lastName = clientRepresentativeInfo.get('lastName');
            contact.email = clientRepresentativeInfo.get('email');
            contact.phoneNumber = clientRepresentativeInfo.get('phoneNumber');
        } else {
            // For regular document requests, use account information (insured)
            contact.firstName = sourceAccount.VRNA__First_Name__c;
            contact.lastName = sourceAccount.VRNA__Last_Name__c;
            contact.email = sourceAccount.VRNA__Email__c;
            contact.phoneNumber = sourceAccount.Phone;
        }

        return contact;
    }

    /**
     * @description Gets list of values for any type documents from document request
     * @param docRequest The document request record
     * @return List<RI_DocumentRequestPayload.Values> List of document values
     */
    private static List<RI_DocumentRequestPayload.Values> getListOfValuesForAnyType(Document_Request__c docRequest) {
        List<RI_DocumentRequestPayload.Values> listOfValuesForAnyType = new List<RI_DocumentRequestPayload.Values>();
        if (String.isBlank(docRequest.Document_Types__c)) {
            return listOfValuesForAnyType;
        }

        List<String> splittedDocTypes = new List<String>();
        String docTypes = docRequest.Document_Types__c;

        if (docTypes.contains(';')) {
            splittedDocTypes = docTypes.split(';');
        } else {
            splittedDocTypes.add(docTypes);
        }

        Map<String, RI_DocumentMapperController.DocumentMapperDTO> documentMappings = RI_DocumentMapperController.getDocumentMappings(
            splittedDocTypes
        );

        for (String docType : splittedDocTypes) {
            if (documentMappings != null && documentMappings.containsKey(docType)) {
                RI_DocumentRequestPayload.Values valuesForAnyType = getValues(
                    docType,
                    docType.toUpperCase().replace(' ', '_'),
                    documentMappings.get(docType).gencode,
                    documentMappings.get(docType).description
                );
                listOfValuesForAnyType.add(valuesForAnyType);
            }
        }

        return listOfValuesForAnyType;
    }

    /**
     * @description Gets list of values for other type documents from document request
     * @param docRequest The document request record
     * @return List<RI_DocumentRequestPayload.Values> List of document values
     */
    private static List<RI_DocumentRequestPayload.Values> getListOfValuesForOtherType(Document_Request__c docRequest) {
        List<RI_DocumentRequestPayload.Values> listOfValuesForOtherType = new List<RI_DocumentRequestPayload.Values>();

        if (String.isBlank(docRequest.Other_Documents__c)) {
            return listOfValuesForOtherType;
        }

        List<String> splitedOtherDocuments = new List<String>();
        String otherDocuments = docRequest.Other_Documents__c;

        if (otherDocuments.contains(',')) {
            splitedOtherDocuments = otherDocuments.split(',');
        } else {
            splitedOtherDocuments.add(otherDocuments);
        }

        for (String docType : splitedOtherDocuments) {
            RI_DocumentRequestPayload.Values valuesForOtherType = getValues(
                docType,
                docType.trim().toUpperCase().replace(' ', '_'),
                'OTH',
                null
            );
            listOfValuesForOtherType.add(valuesForOtherType);
        }

        return listOfValuesForOtherType;
    }
}

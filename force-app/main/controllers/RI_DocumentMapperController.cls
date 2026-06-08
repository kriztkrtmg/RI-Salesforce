/**
 * @description       : Controller class for managing document mapping functionality.
 *                      This class provides methods to fetch document types and their mappings based on various criteria.
 * @author            : Ranjan
 * @last modified on  : 09-04-2025
 **/

public with sharing class RI_DocumentMapperController {
    /**
     * @description Data Transfer Object (DTO) class for Document Mapper.
     * Encapsulates the data of a Document_Mapper__c record into a structured format.
     */
    public class DocumentMapperDTO {
        /**
         * @description Label of the document
         */
        public String label { get; set; }

        /**
         * @description GenCode of the document
         */
        public String gencode { get; set; }

        /**
         * @description Description of the document
         */
        public String description { get; set; }

        /**
         * @description Whether the document should be requested via esign
         */
        public Boolean esignRequested { get; set; }

        /**
         * @description Whether the document should be requested from the customer
         */
        public Boolean isCustomerFacing { get; set; }

        /**
         * @description Constructor to initialize the DTO with a `Document_Mapper__c` record.
         *
         * @param record Document_Mapper__c record to map data from.
         */
        public DocumentMapperDTO(Document_Mapper__c record) {
            this.label = record.Document_Label__c;
            this.gencode = record.VDocs_GenCode__c;
            this.description = record.Description__c;
            this.esignRequested = record.Esign_Requested__c;
            this.isCustomerFacing = record.Customer_Facing__c;
        }
    }

    /**
     * @description Fetches a list of document labels based on sObject type, department type, and policy type.
     *
     * @param sObjectType The API name of the sObject (e.g., Account, Case).
     * @param departmentType The type of the department.
     * @param policyType The type of policy.
     * @return A list of document labels matching the criteria.
     * @throws AuraHandledException if there is an error during execution.
     */
    @AuraEnabled(cacheable=true)
    public static List<String> getDocumentTypesByDepartmentByPolicyType(
        String sObjectType,
        String departmentType,
        String policyType
    ) {
        try {
            // Validate input parameters
            if (sObjectType != null && departmentType != null && policyType != null) {
                // Query document mapper records based on input criteria
                List<Document_Mapper__c> records = RI_DocumentMapperSelector.getByDepartmentTypePolicyType(
                    sObjectType,
                    departmentType,
                    policyType
                );

                // Extract document labels
                List<String> docTypes = new List<String>();
                for (Document_Mapper__c record : records) {
                    docTypes.add(record.Document_Label__c);
                }
                return docTypes;
            } else {
                // Return an empty list if any parameter is null
                return new List<String>();
            }
        } catch (Exception e) {
            // Handle any exceptions and throw an AuraHandledException for the LWC/Aura component
            throw new AuraHandledException('Error getting Document Types: ' + e.getMessage());
        }
    }

    /**
     * @description Fetches a list of Document_Mapper__c records based on sObject type, department type, and policy type.
     *              Returns all matching records without filtering by customer-facing status.
     *
     * @param sObjectType The API name of the sObject (e.g., Account, Case).
     * @param departmentType Department associated with Policy.
     * @param policyType Policy Type.
     * @return A list of Document_Mapper__c records matching the criteria.
     */
    @AuraEnabled(cacheable=true)
    public static List<Document_Mapper__c> getDocumentMapperForCustomer(
        String sObjectType,
        String departmentType,
        String policyType,
        Id recordId,
        Id priorExpiredPolicyId,
        Id issuingCarrierId
    ) {
        try {
            // Validate input parameters
            if (sObjectType != null && departmentType != null && policyType != null) {
                // Query document mapper records based on input criteria
                // Return all matching records without filtering by customer-facing
                List<Document_Mapper__c> mappers = RI_DocumentMapperSelector.getByDepartmentTypePolicyType(
                    sObjectType,
                    departmentType,
                    policyType
                );
                // Narrow the required flag based on the policy's business classification when configured.
                // priorExpiredPolicyId and issuingCarrierId are supplied by the LWC so that a change to
                // either the prior policy lookup or the issuing carrier re-fires this cacheable wire and
                // the requirement re-evaluates without a manual page refresh.
                applyBusinessClassRequirement(mappers, sObjectType, recordId, priorExpiredPolicyId, issuingCarrierId);
                return mappers;
            } else {
                // Return an empty list if any parameter is null
                return new List<Document_Mapper__c>();
            }
        } catch (Exception e) {
            // Handle any exceptions and throw an AuraHandledException for the LWC/Aura component
            throw new AuraHandledException('Error getting Document Mapper records: ' + e.getMessage());
        }
    }

    /**
     * @description Adjusts each mapper's Is_Required__c based on the policy's business classification.
     *              A mapper that is required AND scoped to specific business classes (via
     *              Required_For_Business_Class__c) stays required only when the policy's classification
     *              is one of those classes; otherwise it is downgraded to not-required.
     *              Mappers with a blank Required_For_Business_Class__c are left untouched, so the
     *              existing Is_Required__c behavior is fully preserved.
     * @param mappers The Document_Mapper__c records to adjust in place
     * @param sObjectType The parent sObject type (business-class narrowing applies to Policy only)
     * @param recordId The parent record Id (Policy)
     * @param priorExpiredPolicyId The policy's prior expired policy (live value from the LWC)
     * @param issuingCarrierId The policy's current issuing carrier (live value from the LWC)
     */
    private static void applyBusinessClassRequirement(
        List<Document_Mapper__c> mappers,
        String sObjectType,
        Id recordId,
        Id priorExpiredPolicyId,
        Id issuingCarrierId
    ) {
        if (mappers == null || mappers.isEmpty() || sObjectType != 'VRNA__Policy__c' || recordId == null) {
            return;
        }
        String classification = RI_PolicyHelper.getBusinessClassification(priorExpiredPolicyId, issuingCarrierId);
        if (String.isBlank(classification)) {
            // Could not classify the policy -> leave the configured Is_Required__c as-is
            return;
        }
        for (Document_Mapper__c mapper : mappers) {
            // Only narrow documents that are required AND scoped to specific business classes.
            // A blank Required_For_Business_Class__c means: ignore this logic, honor Is_Required__c only.
            if (mapper.Is_Required__c == true && String.isNotBlank(mapper.Required_For_Business_Class__c)) {
                Set<String> requiredForClasses = new Set<String>(mapper.Required_For_Business_Class__c.split(';'));
                if (!requiredForClasses.contains(classification)) {
                    mapper.Is_Required__c = false;
                }
            }
        }
    }

    /**
     * @description Fetches document mappings based on a list of document labels.
     *
     * @param docTypes A list of document labels to fetch mappings for.
     * @return A map of document label and its corresponding DocumentMapperDTO objects containing document details.
     */
    public static Map<String, DocumentMapperDTO> getDocumentMappings(List<String> docTypes) {
        // Validate input parameter
        if (docTypes != null && !docTypes.isEmpty()) {
            // Query document mapper records for the provided document labels
            List<Document_Mapper__c> records = RI_DocumentMapperSelector.getByLabels(docTypes);

            // Map records to DTO objects
            Map<String, DocumentMapperDTO> dtos = new Map<String, DocumentMapperDTO>();
            for (Document_Mapper__c record : records) {
                dtos.put(record.Document_Label__c, new DocumentMapperDTO(record));
            }
            return dtos;
        } else {
            // Return an empty map if input is null or empty
            return new Map<String, DocumentMapperDTO>();
        }
    }
}

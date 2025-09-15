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

                return filterCustomerFacingRecords(records);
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

    /**
     * @description Filters customer facing records from a list of Document_Mapper__c records.
     *
     * @param records List of Document_Mapper__c records to filter.
     * @return A list of Document_Mapper__c records that are customer facing.
     */
    private static List<Document_Mapper__c> filterCustomerFacingRecords(List<Document_Mapper__c> records) {
        List<Document_Mapper__c> customerFacingRecords = new List<Document_Mapper__c>();
        for (Document_Mapper__c record : records) {
            if (
                record.Is_Applicable_For_All_Types__c ||
                (record.Customer_Facing__c == true && String.isNotBlank(record.Description__c))
            ) {
                customerFacingRecords.add(record);
            }
        }
        return customerFacingRecords;
    }
}

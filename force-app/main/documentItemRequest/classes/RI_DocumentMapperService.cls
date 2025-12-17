/**
 * @description Service class for Document_Mapper__c operations
 *              Handles finding and mapping Document_Mapper__c records to Document_Item__c
 * @author Auto
 * @group Document Management
 */
public with sharing class RI_DocumentMapperService {
    /**
     * @description Get Document_Mapper__c records by gen code
     * @param genCodes Set of gen codes to query
     * @return Map of gen code to Document_Mapper__c
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Map<String, Document_Mapper__c> getMappersByGenCode(Set<String> genCodes) {
        Map<String, Document_Mapper__c> mapperByGenCode = new Map<String, Document_Mapper__c>();

        if (genCodes == null || genCodes.isEmpty()) {
            return mapperByGenCode;
        }

        List<Document_Mapper__c> mappers = [
            SELECT
                Id,
                VDocs_GenCode__c,
                Document_Label__c,
                Agent_Document_Label__c,
                Customer_Document_Label__c,
                Description__c,
                Is_Required__c,
                Customer_Facing__c,
                Esign_Requested__c,
                Parent_Field_API_Name__c
            FROM Document_Mapper__c
            WHERE VDocs_GenCode__c IN :genCodes
        ];

        for (Document_Mapper__c mapper : mappers) {
            mapperByGenCode.put(mapper.VDocs_GenCode__c, mapper);
        }

        return mapperByGenCode;
    }

    /**
     * @description Apply Document_Mapper__c properties to Document_Item__c
     * @param item Document_Item__c record to update
     * @param mapper Document_Mapper__c record (can be null)
     * @param fallbackDocType Fallback document type if mapper is not found
     */
    public static void applyMapperToDocumentItem(
        Document_Item__c item,
        Document_Mapper__c mapper,
        String fallbackDocType
    ) {
        if (mapper == null) {
            // Use fallback values
            item.Document_Type__c = fallbackDocType;
            item.Agent_Document_Label__c = fallbackDocType;
            item.Customer_Document_Label__c = fallbackDocType;
            item.Is_Internal__c = false;
            item.Needs_ESign__c = false;
            item.Is_Required__c = false;
            return;
        }

        // Try to set mapper ID if there's a lookup field
        setMapperIdOnItem(item, mapper.Id);

        // Use mapper labels if available
        item.Document_Type__c = String.isNotBlank(mapper.Document_Label__c)
            ? mapper.Document_Label__c
            : fallbackDocType;
        item.Agent_Document_Label__c = String.isNotBlank(mapper.Agent_Document_Label__c)
            ? mapper.Agent_Document_Label__c
            : item.Document_Type__c;
        item.Customer_Document_Label__c = String.isNotBlank(mapper.Customer_Document_Label__c)
            ? mapper.Customer_Document_Label__c
            : item.Document_Type__c;

        // Set mapper properties
        if (String.isNotBlank(mapper.Description__c)) {
            item.Document_Description__c = mapper.Description__c;
        }
        item.Is_Required__c = mapper.Is_Required__c != null ? mapper.Is_Required__c : false;
        // Customer_Facing__c is inverse of Is_Internal__c
        item.Is_Internal__c = mapper.Customer_Facing__c != null ? !mapper.Customer_Facing__c : false;
        item.Needs_ESign__c = mapper.Esign_Requested__c != null ? mapper.Esign_Requested__c : false;
        item.Parent_Field_API_Name__c = mapper.Parent_Field_API_Name__c;
    }

    /**
     * @description Set mapper ID on document item, checking for common field name variations
     * @param item Document_Item__c record
     * @param mapperId Document_Mapper__c ID
     */
    public static void setMapperIdOnItem(Document_Item__c item, Id mapperId) {
        String[] possibleFieldNames = new List<String>{ 'Mapper_Id__c', 'Document_Mapper__c', 'Mapper__c' };
        Boolean mapperIdSet = false;

        for (String fieldName : possibleFieldNames) {
            try {
                Schema.SObjectField field = Schema.SObjectType.Document_Item__c.fields.getMap().get(fieldName);
                if (field != null) {
                    item.put(fieldName, mapperId);
                    mapperIdSet = true;
                    Logger.debug('@@Set mapper ID on field: ' + fieldName);
                    break;
                }
            } catch (Exception e) {
                // Continue to next field name if this one doesn't exist
                Logger.debug('@@Field ' + fieldName + ' not found: ' + e.getMessage());
            }
        }

        if (!mapperIdSet) {
            Logger.debug('@@No mapper lookup field found on Document_Item__c');
        }
    }
}

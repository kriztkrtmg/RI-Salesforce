/**
 * @description Utility class for mapping DTO objects to Salesforce record objects.
 *              This class provides field mapping functionality to convert RI_SFObjectDTO
 *              structures into their corresponding Salesforce record formats.
 */
public class RI_SFObjectDtoFieldMapper {
    /**
     * @description Main processor method that converts a DataContainer DTO into Salesforce records.
     * @param data The DataContainer DTO containing information to be converted
     * @return Map<String, Object> A map where keys are Salesforce object names and values are
     *         either single records or lists of records ready for DML operations
     */
    public static Map<String, Object> processor(RI_SFObjectDTO.DataContainer data) {
        Map<String, Object> salesforceRecords = new Map<String, Object>();

        if (data.policy != null) {
            VRNA__Policy__c policyRecord = RI_SFObjectDtoPolicyFieldMapper.doMap(data.policy);
            salesforceRecords.put('VRNA__Policy__c', policyRecord);
        }

        if (data.account != null) {
            Account accountRecord = RI_SFObjectDtoAccountFieldMapper.doMap(data.account);
            salesforceRecords.put('Account', accountRecord);
        }

        if (data.plCoverage != null) {
            VRNA__PL_Coverage_Options__c plCoverageRecord = RI_SFObjectDtoPLCoverageFieldMapper.doMap(data.plCoverage);
            salesforceRecords.put('VRNA__PL_Coverage_Options__c', plCoverageRecord);
        }

        if (data.property != null) {
            Property__c propertyRecord = RI_SFObjectDtoPropertyFieldMapper.doMap(data.property);
            salesforceRecords.put('Property__c', propertyRecord);
        }

        if (data.proposedCarriers != null) {
            List<Proposed_Carrier__c> proposedCarrierRecords = new List<Proposed_Carrier__c>();
            for (RI_SFObjectDTO.ProposedCarrierDTO proposedCarrier : data.proposedCarriers) {
                Proposed_Carrier__c proposedCarrierRecord = RI_SFObjectDtoProposedCarrierFieldMapper.doMap(
                    proposedCarrier
                );
                proposedCarrierRecords.add(proposedCarrierRecord);
            }
            salesforceRecords.put('Proposed_Carrier__c', proposedCarrierRecords);
        }

        return salesforceRecords;
    }
}

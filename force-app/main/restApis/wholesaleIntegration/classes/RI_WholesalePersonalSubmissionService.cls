public with sharing class RI_WholesalePersonalSubmissionService {
    public static Map<String, Object> createSubmission(RI_WholesaleDTO.PersonalDTO personalDTO) {
        Map<String, Object> salesforceRecords = new Map<String, Object>();
        RI_SFObjectDTO.DataContainer container = RI_WholesalePersonalMapper.processor(personalDTO);
        salesforceRecords = RI_SFObjectDtoFieldMapper.processor(processedData);
        return salesforceRecords;
    }
}

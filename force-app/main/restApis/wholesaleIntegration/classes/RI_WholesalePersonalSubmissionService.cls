public with sharing class RI_WholesalePersonalSubmissionService {
    public static Map<String, Object> createSubmission(RI_WholesaleDTO.PersonalDTO personalDTO) {
        Map<String, Object> result = new Map<String, Object>();
        result.put('personalDTO', personalDTO);
        result.put('submissionId', personalDTO?.submissionId);
        result.put('insuredId', personalDTO?.insured?.insuredId);
        result.put('accountName', personalDTO?.insured?.accountName);
        result.put('policyCount', personalDTO?.policies?.size());
        result.put('message', 'Personal submission received successfully');
        return result;
    }
}

@SuppressWarnings( 'PMD.EmptyStatementBlock, PMD.ExcessivePublicCount, PMD.TooManyFields, PMD.NcssConstructorCount, PMD.CognitiveComplexity')
public class RI_QuestionRequestWrapper {
    
    @AuraEnabled public String quoteRequestId { get; set; }
    @AuraEnabled public String assetType { get; set; }
    @AuraEnabled public String questionCategory { get; set; }
    @AuraEnabled public List<RI_QuestionWrapper> questions { get; set; }
    @AuraEnabled public String selectedAssetId { get; set; }
    @AuraEnabled public List<List<RI_QuestionWrapper>> formEntries { get; set; }

    public class ProcessedRequestWrapper {
        @AuraEnabled public Quote_Request__c quoteRequest { get; set; }
        @AuraEnabled public String questionCategory { get; set; }
        @AuraEnabled public List<RI_ QuotingQuestionHelper.PopulatedQuestionWrapper> questionWrappers { get; set; }
        @AuraEnabled public SObject selectedAsset { get; set; }
        @AuraEnabled public List<RI_QuestionWrapper> questions { get; set; }
        @AuraEnabled public List<List<RI_QuestionWrapper>> formEntries { get; set; }
        @AuraEnabled public List<Map<String,Object>> accidentViolations { get; set; }
    }

    public ProcessedRequestWrapper getProcessedRequestWrapper(Quote_Request__c quoteRequest) {
        ProcessedRequestWrapper wrapper = new ProcessedRequestWrapper();
        wrapper.quoteRequest = quoteRequest;
        wrapper.questionCategory = questionCategory;
        wrapper.questions = questions;
        wrapper.formEntries = formEntries;
        return wrapper;
    }

}
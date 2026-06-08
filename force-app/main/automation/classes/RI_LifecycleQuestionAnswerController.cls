/**
 * @description Apex controller for the lifecycle question-answer framework.
 */
public with sharing class RI_LifecycleQuestionAnswerController {
    @AuraEnabled(cacheable=true)
    public static RI_LifecycleQuestionAnswerHelper.QuestionFrameworkContext loadFramework(String automationId) {
        return RI_LifecycleQuestionAnswerHelper.loadFramework(automationId);
    }

    @AuraEnabled
    public static RI_LifecycleQuestionAnswerHelper.SaveResult saveFramework(
        String automationId,
        List<RI_LifecycleQuestionAnswerHelper.QuestionAnswerInput> answers
    ) {
        return RI_LifecycleQuestionAnswerHelper.saveFramework(automationId, answers);
    }

    @AuraEnabled
    public static RI_LifecycleQuestionAnswerHelper.QuestionAdminContext loadQuestionAdmin(String objectType) {
        return RI_LifecycleQuestionAnswerHelper.loadQuestionAdmin(objectType);
    }

    @AuraEnabled
    public static List<RI_LifecycleQuestionAnswerHelper.QuestionRowWrapper> loadQuestionsByObjectType(
        String objectType
    ) {
        return RI_LifecycleQuestionAnswerHelper.loadQuestionsByObjectType(objectType);
    }

    @AuraEnabled
    public static RI_LifecycleQuestionAnswerHelper.QuestionAdminRow saveQuestionDefinition(
        RI_LifecycleQuestionAnswerHelper.QuestionDefinitionInput input
    ) {
        return RI_LifecycleQuestionAnswerHelper.saveQuestionDefinition(input);
    }

    @AuraEnabled
    public static void deleteQuestionDefinition(String questionId) {
        RI_LifecycleQuestionAnswerHelper.deleteQuestionDefinition(questionId);
    }
}

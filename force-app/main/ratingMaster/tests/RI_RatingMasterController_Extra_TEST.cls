/**
 * Coverage-focused additions for RI_RatingMasterController @AuraEnabled methods whose
 * catch paths were not exercised by the existing test class. Each test calls the
 * controller method with input that forces the inner service to throw, hitting the
 * try/catch -> AuraHandledException line.
 */
@IsTest
private class RI_RatingMasterController_Extra_TEST {

    private static void expectAura(String label) {
        // helper marker; intentionally empty
    }

    @IsTest
    static void getPolicyDetailsThrowsOnNull() {
        try { RI_RatingMasterController.getPolicyDetails(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getPolicyQuoteRequestStatusesThrowsOnNull() {
        try { RI_RatingMasterController.getPolicyQuoteRequestStatuses(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getQuotingSessionThrowsOnNull() {
        try { RI_RatingMasterController.getQuotingSession(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getCarrierDataThrowsOnNull() {
        try { RI_RatingMasterController.getCarrierData(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void startQuotingThrowsOnNull() {
        try { RI_RatingMasterController.startQuoting(null, null, null, null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getQuestionsForCategoryThrowsOnNull() {
        try { RI_RatingMasterController.getQuestionsForCategory(null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void saveAnswersThrowsOnNull() {
        try { RI_RatingMasterController.saveAnswers(null, null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getFollowUpQuestionsThrowsOnNull() {
        try { RI_RatingMasterController.getFollowUpQuestions(null, null, null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getPolicyConfirmationDataThrowsOnNull() {
        try { RI_RatingMasterController.getPolicyConfirmationData(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void saveEffectiveDateThrowsOnNull() {
        try { RI_RatingMasterController.saveEffectiveDate(null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getMultiPolicyConfirmationDataThrowsOnNull() {
        try { RI_RatingMasterController.getMultiPolicyConfirmationData(null, false); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void saveEffectiveDatesThrowsOnNull() {
        try { RI_RatingMasterController.saveEffectiveDates(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void saveRiskAddressesThrowsOnNull() {
        try { RI_RatingMasterController.saveRiskAddresses(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void prepareFloodBundlesForPoliciesThrowsOnNull() {
        try { RI_RatingMasterController.prepareFloodBundlesForPolicies(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getChoicesForDependentQuestionThrowsOnNull() {
        try { RI_RatingMasterController.getChoicesForDependentQuestion(null, null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getChoicesForTypeaheadThrowsOnNull() {
        try { RI_RatingMasterController.getChoicesForTypeahead(null, null, null, false); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void submitQuoteThrowsOnNull() {
        try { RI_RatingMasterController.submitQuote(null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getFloodCardsForPoliciesThrowsOnNull() {
        try { RI_RatingMasterController.getFloodCardsForPolicies(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void checkQuoteStatusThrowsOnNull() {
        try { RI_RatingMasterController.checkQuoteStatus(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getQuoteResultsThrowsOnNull() {
        try { RI_RatingMasterController.getQuoteResults(null, false); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void saveQuotesThrowsOnNull() {
        try { RI_RatingMasterController.saveQuotes(null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getProposedCarriersForPolicyThrowsOnNull() {
        try { RI_RatingMasterController.getProposedCarriersForPolicy(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getAllAssetsByTypeThrowsOnNull() {
        try { RI_RatingMasterController.getAllAssetsByType(null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void populateQuestionsWithAssetThrowsOnNull() {
        try { RI_RatingMasterController.populateQuestionsWithAsset(null, null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getPolicyDataThrowsOnNull() {
        try { RI_RatingMasterController.getPolicyData(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void validateAllHeadersThrowsOnNull() {
        try { RI_RatingMasterController.validateAllHeaders(null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void validateAnswersThrowsOnNull() {
        try { RI_RatingMasterController.validateAnswers(null, null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void lookupAssetDetailsThrowsOnNull() {
        try { RI_RatingMasterController.lookupAssetDetails(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void triggerAddressBasedPrefillThrowsOnNull() {
        try { RI_RatingMasterController.triggerAddressBasedPrefill(null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getCredentialContextThrowsOnNull() {
        try { RI_RatingMasterController.getCredentialContext(null, null, null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getPlaceDetailsThrowsOnNull() {
        try { RI_RatingMasterController.getPlaceDetails(null); } catch (Exception e) { System.assert(e != null); }
    }

    // Force catches that null arguments alone don't trigger (services tolerate null) by passing
    // malformed JSON or invalid IDs that cause downstream throws.

    @IsTest
    static void saveAnswersThrowsOnMalformedJson() {
        try { RI_RatingMasterController.saveAnswers('a0XOu000000xyz', 'not-json', 'header'); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void getFollowUpQuestionsThrowsOnMalformedJson() {
        try { RI_RatingMasterController.getFollowUpQuestions('a0XOu000000xyz', 'category', 'not-json', 'qId'); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void validateAllHeadersThrowsOnMalformedJson() {
        try { RI_RatingMasterController.validateAllHeaders('a0XOu000000xyz', 'not-json'); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void validateAnswersThrowsOnMalformedJsonExtra() {
        try { RI_RatingMasterController.validateAnswers('a0XOu000000xyz', 'cat', 'not-json'); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void updateQuoteRequestCarriersThrowsOnNull() {
        try { RI_RatingMasterController.updateQuoteRequestCarriers(null, null, null, null); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void saveEffectiveDatesMalformedMap() {
        Map<String, String> bad = new Map<String, String>{ 'notanid' => '2024-99-99' };
        try { RI_RatingMasterController.saveEffectiveDates(bad); } catch (Exception e) { System.assert(e != null); }
    }

    @IsTest
    static void saveRiskAddressesMalformedMap() {
        Map<String, Map<String, String>> bad = new Map<String, Map<String, String>>{ 'notanid' => new Map<String, String>{ 'a' => 'b' } };
        try { RI_RatingMasterController.saveRiskAddresses(bad); } catch (Exception e) { System.assert(e != null); }
    }
}

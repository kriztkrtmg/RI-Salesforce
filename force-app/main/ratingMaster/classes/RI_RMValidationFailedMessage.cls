/**
 * Cloned from RI_ValidationFailedMessage for ratingMaster independence.
 * Phoenix /validations response element — one per failed question.
 */
public class RI_RMValidationFailedMessage {
    @AuraEnabled
    public String questionId;
    @AuraEnabled
    public String acordPath;
    @AuraEnabled
    public String errorMessage;
    @AuraEnabled
    public String category;
}

/**
 * @description Utility class for throwing consistent exceptions across the org.
 */
public class RI_ExceptionUtils {
    /**
     * @description Throws an AuraHandledException with the given message.
     * @param message - The error message to be shown.
     * @throws AuraHandledException
     */
    public static void throwAuraHandledException(String message) {
        AuraHandledException e = new AuraHandledException(message);
        e.setMessage(message);
        throw e;
    }

    /**
     * @description Extracts user-friendly error messages from DML exceptions.
     * @param dmlEx The DML exception to process
     * @return A user-friendly error message
     */
    public static String extractUserFriendlyMessage(DmlException dmlEx) {
        String firstMessage = dmlEx.getDmlMessage(0);

        if (String.isBlank(firstMessage)) {
            return 'Unable to update the record. Please check with your administrator.';
        }

        // Determine the error type and handle accordingly
        String errorType = getDmlErrorType(firstMessage);

        switch on errorType {
            when 'FIELD_CUSTOM_VALIDATION_EXCEPTION' {
                return extractValidationMessage(firstMessage);
            }
            when 'REQUIRED_FIELD_MISSING' {
                return 'Required field is missing. Please check all required fields and try again.';
            }
            when 'FIELD_FILTER_VALIDATION_EXCEPTION' {
                return 'Field validation error. Please check the field values and try again.';
            }
            when 'INSUFFICIENT_ACCESS_OR_READONLY' {
                return 'Insufficient access to update this record. Please contact your administrator.';
            }
            when 'DUPLICATE_VALUE' {
                return 'Duplicate value found. Please check for existing records with the same information.';
            }
            when else {
                return firstMessage;
            }
        }
    }

    /**
     * @description Determines the type of DML error from the error message.
     * @param message The DML error message
     * @return The error type or 'UNKNOWN' if not recognized
     */
    private static String getDmlErrorType(String message) {
        if (message.contains('FIELD_CUSTOM_VALIDATION_EXCEPTION')) {
            return 'FIELD_CUSTOM_VALIDATION_EXCEPTION';
        }
        if (message.contains('REQUIRED_FIELD_MISSING')) {
            return 'REQUIRED_FIELD_MISSING';
        }
        if (message.contains('FIELD_FILTER_VALIDATION_EXCEPTION')) {
            return 'FIELD_FILTER_VALIDATION_EXCEPTION';
        }
        if (message.contains('INSUFFICIENT_ACCESS_OR_READONLY')) {
            return 'INSUFFICIENT_ACCESS_OR_READONLY';
        }
        if (message.contains('DUPLICATE_VALUE')) {
            return 'DUPLICATE_VALUE';
        }
        return 'UNKNOWN';
    }

    /**
     * @description Extracts the validation message from FIELD_CUSTOM_VALIDATION_EXCEPTION.
     * @param message The DML error message
     * @return The extracted validation message
     */
    private static String extractValidationMessage(String message) {
        String validationException = 'FIELD_CUSTOM_VALIDATION_EXCEPTION, ';
        Integer startIndex = message.indexOf(validationException);

        if (startIndex != -1) {
            startIndex += validationException.length();
            Integer endIndex = message.indexOf(': []', startIndex);
            if (endIndex == -1) {
                endIndex = message.length();
            }

            String validationMessage = message.substring(startIndex, endIndex).trim();
            return validationMessage;
        }

        // Fallback: return the validation message without technical details
        String validationMessage = message.substring(message.indexOf(':') + 1).trim();
        return 'Validation error: ' + validationMessage;
    }
}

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
}

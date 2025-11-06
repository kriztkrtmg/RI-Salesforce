/**
 * @description Helper class for building user-related maps in communication automation system
 * Handles queries for producer, account manager, and CSR user records
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_CommAutomationUserBuilder {
    /**
     * @description Builds producer user map
     * @param producerIds Set of producer user IDs
     * @return Map<Id, User> Map of producer user IDs to User records
     */
    public static Map<Id, User> buildProducerUserMap(Set<Id> producerIds) {
        if (producerIds.isEmpty() || !Schema.sObjectType.User.isAccessible()) {
            return new Map<Id, User>();
        }

        String fieldList = RI_CommAutomationDataBuilder.buildDynamicFieldList('User');
        String query =
            'SELECT ' +
            String.escapeSingleQuotes(fieldList) +
            ' FROM User WHERE Id IN :producerIds AND Email != NULL';

        Logger.info('buildProducerUserMap: Executing query: ' + query);

        List<User> users = Database.query(query);
        return new Map<Id, User>(users);
    }

    /**
     * @description Builds account manager user map
     * @param accountManagerIds Set of account manager user IDs
     * @return Map<Id, User> Map of account manager user IDs to User records
     */
    public static Map<Id, User> buildAccountManagerUserMap(Set<Id> accountManagerIds) {
        if (accountManagerIds.isEmpty() || !Schema.sObjectType.User.isAccessible()) {
            return new Map<Id, User>();
        }

        String fieldList = RI_CommAutomationDataBuilder.buildDynamicFieldList('User');
        String query =
            'SELECT ' +
            String.escapeSingleQuotes(fieldList) +
            ' FROM User WHERE Id IN :accountManagerIds AND Email != NULL';

        Logger.info('buildAccountManagerUserMap: Executing query: ' + query);

        List<User> users = Database.query(query);
        return new Map<Id, User>(users);
    }

    /**
     * @description Builds CSR user map
     * @param csrIds Set of CSR user IDs
     * @return Map<Id, User> Map of CSR user IDs to User records
     */
    public static Map<Id, User> buildCSRUserMap(Set<Id> csrIds) {
        if (csrIds.isEmpty() || !Schema.sObjectType.User.isAccessible()) {
            return new Map<Id, User>();
        }

        String fieldList = RI_CommAutomationDataBuilder.buildDynamicFieldList('User');
        String query =
            'SELECT ' +
            String.escapeSingleQuotes(fieldList) +
            ' FROM User WHERE Id IN :csrIds AND Email != NULL';

        Logger.info('buildCSRUserMap: Executing query: ' + query);

        List<User> users = Database.query(query);
        return new Map<Id, User>(users);
    }
}

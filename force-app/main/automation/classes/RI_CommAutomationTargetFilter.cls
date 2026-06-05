/**
 * @description Helper class for filtering records based on target agencies and producers
 * @author Renegade
 * @date 2025
 */
public with sharing class RI_CommAutomationTargetFilter {
    /**
     * @description Applies agency and producer filters to WHERE clause
     * @param baseWhereClause The base WHERE clause
     * @param automation The automation configuration
     * @return String The WHERE clause with agency/producer filters applied
     */
    public static String applyTargetFilters(String baseWhereClause, Communication_Automation__c automation) {
        String whereClause = baseWhereClause;

        Boolean hasAgencyTargets = String.isNotBlank(automation.Target_Agencies__c);
        Boolean hasProducerTargets = String.isNotBlank(automation.Target_Producers__c);
        Boolean ownerIsAdmin = false;
        if (automation.Owner != null && automation.Owner.Profile != null) {
            ownerIsAdmin = automation.Owner.Profile.Name == 'System Administrator';
        } else if (
            automation.OwnerId == UserInfo.getUserId() && RI_CommAutomationUserPermissions.isSystemAdministrator()
        ) {
            ownerIsAdmin = true;
        }

        // Agency Managers/Owners should NOT default to their own producer scope when no
        // explicit targets are provided. For manager-owned automations, leaving agencies
        // and producers blank means "all members" (subject to user subscriptions).
        Boolean ownerIsAgencyManager =
            automation.OwnerId != null && RI_CommAutomationUserPermissions.isAgencyManager(automation.OwnerId);

        Boolean shouldDefaultToOwner =
            !hasAgencyTargets &&
            !hasProducerTargets &&
            !ownerIsAdmin &&
            !ownerIsAgencyManager &&
            String.isNotBlank(automation.OwnerId);

        Logger.info(
            'applyTargetFilters -> targetObject=' +
                automation.Target_Object__c +
                ', hasAgencyTargets=' +
                hasAgencyTargets +
                ', hasProducerTargets=' +
                hasProducerTargets +
                ', shouldDefaultToOwner=' +
                shouldDefaultToOwner
        );

        // If target agencies are specified, add agency filter
        if (hasAgencyTargets) {
            whereClause = addAgencyFilter(whereClause, automation);
        }

        // If target producers are specified, add producer filter
        if (hasProducerTargets || shouldDefaultToOwner) {
            whereClause = addProducerFilter(whereClause, automation, shouldDefaultToOwner);
        }

        return whereClause;
    }

    /**
     * @description Adds agency filter to WHERE clause
     * @param whereClause The current WHERE clause
     * @param automation The automation configuration
     * @return String The WHERE clause with agency filter added
     */
    private static String addAgencyFilter(String whereClause, Communication_Automation__c automation) {
        List<String> agencyIds = parseCommaSeparatedIds(automation.Target_Agencies__c);

        if (agencyIds.isEmpty()) {
            Logger.info('addAgencyFilter -> no agency identifiers found, returning original whereClause.');
            return whereClause;
        }

        // Build agency filter based on target object
        String agencyFilter = buildAgencyFilter(automation.Target_Object__c, agencyIds);

        if (String.isBlank(agencyFilter)) {
            Logger.info('addAgencyFilter -> agency filter is blank for targetObject=' + automation.Target_Object__c);
            return whereClause;
        }

        Logger.info('addAgencyFilter -> applying agency filter: ' + agencyFilter);

        return appendFilter(whereClause, agencyFilter);
    }

    /**
     * @description Adds producer filter to WHERE clause
     * @param whereClause The current WHERE clause.
     * @param automation The automation configuration driving targeting.
     * @param includeOwnerByDefault Whether to include the automation owner when no producers are specified.
     * @return String The WHERE clause with producer filter added.
     */
    private static String addProducerFilter(
        String whereClause,
        Communication_Automation__c automation,
        Boolean includeOwnerByDefault
    ) {
        List<String> producerIdentifiers = parseCommaSeparatedIds(automation.Target_Producers__c);
        if (includeOwnerByDefault && String.isNotBlank(automation.OwnerId)) {
            producerIdentifiers.add(automation.OwnerId);
        }

        Logger.info(
            'addProducerFilter -> includeOwnerByDefault=' +
                includeOwnerByDefault +
                ', identifiersCount=' +
                producerIdentifiers.size()
        );

        // Build producer filter based on target object
        String producerFilter = buildProducerFilter(automation.Target_Object__c, producerIdentifiers);

        if (String.isBlank(producerFilter)) {
            Logger.info(
                'addProducerFilter -> producer filter is blank for targetObject=' + automation.Target_Object__c
            );
            return whereClause;
        }

        Logger.info('addProducerFilter -> applying producer filter: ' + producerFilter);

        return appendFilter(whereClause, producerFilter);
    }

    /**
     * @description Builds agency filter clause based on object type.
     *              Target_Agencies__c stores Agency__c IDs, but Policy.VRNA__Branch__c and
     *              Account.Branch__c are PICKLISTS whose values are agency NAMES (not IDs).
     *              So we resolve IDs → Names before building the SOQL clause.
     * @param targetObject The target object API name
     * @param agencyIds List of agency IDs
     * @return String The agency filter clause
     */
    private static String buildAgencyFilter(String targetObject, List<String> agencyIds) {
        // Determine which field on the target object holds the agency-name picklist value.
        String fieldName;
        if (targetObject == 'VRNA__Policy__c') {
            fieldName = 'VRNA__Branch__c';
        } else if (targetObject == 'Account') {
            fieldName = 'Branch__c';
        } else if (targetObject == 'VRNA__Change_Request_Endorsement__c') {
            fieldName = 'VRNA__Policy__r.VRNA__Branch__c';
        } else {
            Logger.info('buildAgencyFilter -> unsupported targetObject=' + targetObject + ', returning empty filter.');
            return '';
        }

        List<String> agencyNames = resolveAgencyNames(agencyIds);
        if (agencyNames.isEmpty()) {
            // Safety: agency targeting was REQUESTED (non-empty Ids) but none resolved to an
            // Agency__c record (deleted/renamed/permission). Returning an empty filter would
            // silently widen the scope to ALL records — far worse than matching none. Return
            // an intentionally-unsatisfiable clause so the count is 0 and the admin notices.
            Logger.warn(
                'buildAgencyFilter -> agency ids did not resolve to any Agency__c.Name. ' +
                    'Returning unsatisfiable filter to prevent unscoped scan. ids=' +
                    agencyIds
            );
            return 'Id = NULL';
        }

        String agencyNameList = buildQuotedStringList(agencyNames);
        Logger.info('buildAgencyFilter -> targetObject=' + targetObject + ', names=' + agencyNameList);
        return fieldName + ' IN (' + agencyNameList + ')';
    }

    /**
     * @description Resolves a list of Agency__c IDs to their Name values. Used because the
     *              Policy/Account Branch picklists store agency names rather than IDs.
     * @param agencyIds List of Agency__c IDs (already trimmed/de-blanked).
     * @return List<String> Corresponding Agency__c.Name values. Empty if none resolve.
     */
    private static List<String> resolveAgencyNames(List<String> agencyIds) {
        List<String> names = new List<String>();
        if (agencyIds == null || agencyIds.isEmpty()) {
            return names;
        }
        if (!Schema.sObjectType.Agency__c.isAccessible()) {
            return names;
        }
        Set<Id> idSet = new Set<Id>();
        for (String raw : agencyIds) {
            try {
                idSet.add((Id) raw);
            } catch (Exception ignore) {
                // Skip malformed Id silently.
            }
        }
        if (idSet.isEmpty()) {
            return names;
        }
        for (Agency__c a : [SELECT Name FROM Agency__c WHERE Id IN :idSet]) {
            if (String.isNotBlank(a.Name)) {
                names.add(a.Name);
            }
        }
        return names;
    }

    /**
     * @description Builds a SOQL-quoted, comma-joined string list (e.g. 'Platform','Charleston').
     *              Escapes embedded single quotes to prevent SOQL injection through agency names.
     */
    private static String buildQuotedStringList(List<String> values) {
        List<String> quoted = new List<String>();
        for (String v : values) {
            quoted.add('\'' + String.escapeSingleQuotes(v) + '\'');
        }
        return String.join(quoted, ',');
    }

    /**
     * @description Builds producer filter clause based on object type
     * @param targetObject The target object API name
     * @param producerIds List of producer user IDs
     * @return String The producer filter clause
     */
    private static String buildProducerFilter(String targetObject, List<String> producerIds) {
        if (producerIds.isEmpty()) {
            Logger.info('buildProducerFilter -> no producer identifiers provided.');
            return '';
        }

        String producerIdList = buildIdListString(producerIds);

        if (targetObject == 'VRNA__Policy__c') {
            Logger.info('buildProducerFilter -> targetObject=VRNA__Policy__c, ids=' + producerIdList);
            return 'VRNA__Primary_Producer__c IN (' + producerIdList + ')';
        } else if (targetObject == 'Account') {
            Logger.info('buildProducerFilter -> targetObject=Account, ids=' + producerIdList);
            return 'VRNA__Primary_Producer__c IN (' + producerIdList + ')';
        } else if (targetObject == 'VRNA__Change_Request_Endorsement__c') {
            Logger.info(
                'buildProducerFilter -> targetObject=VRNA__Change_Request_Endorsement__c, ids=' + producerIdList
            );
            return 'VRNA__Policy__r.VRNA__Primary_Producer__c IN (' + producerIdList + ')';
        }

        Logger.info('buildProducerFilter -> unsupported targetObject=' + targetObject + ', returning empty filter.');
        return '';
    }

    /**
     * @description Parses comma-separated IDs into a list
     * @param commaSeparatedIds Comma-separated string of IDs
     * @return List<String> List of trimmed IDs
     */
    private static List<String> parseCommaSeparatedIds(String commaSeparatedIds) {
        List<String> ids = new List<String>();

        if (String.isBlank(commaSeparatedIds)) {
            return ids;
        }

        for (String id : commaSeparatedIds.split(',')) {
            String trimmedId = id.trim();
            if (String.isNotBlank(trimmedId)) {
                ids.add(trimmedId);
            }
        }

        return ids;
    }

    /**
     * @description Builds a SOQL-formatted list of IDs
     * @param ids List of IDs
     * @return String SOQL-formatted ID list (e.g., '\'id1\',\'id2\'')
     */
    private static String buildIdListString(List<String> ids) {
        List<String> quotedIds = new List<String>();

        for (String id : ids) {
            quotedIds.add('\'' + String.escapeSingleQuotes(id) + '\'');
        }

        return String.join(quotedIds, ',');
    }

    /**
     * @description Appends a filter to an existing WHERE clause
     * @param whereClause The existing WHERE clause
     * @param filter The filter to append
     * @return String The combined WHERE clause
     */
    private static String appendFilter(String whereClause, String filter) {
        if (String.isBlank(whereClause)) {
            return filter;
        }

        return whereClause + ' AND ' + filter;
    }

    /**
     * @description Parses comma-separated IDs into a set
     * @param commaSeparatedIds Comma-separated string of IDs
     * @return Set<String> Set of IDs
     */
    private static Set<String> parseIdSet(String commaSeparatedIds) {
        Set<String> ids = new Set<String>();

        if (String.isBlank(commaSeparatedIds)) {
            return ids;
        }

        for (String id : commaSeparatedIds.split(',')) {
            String trimmedId = id.trim();
            if (String.isNotBlank(trimmedId)) {
                ids.add(trimmedId);
            }
        }

        return ids;
    }
}

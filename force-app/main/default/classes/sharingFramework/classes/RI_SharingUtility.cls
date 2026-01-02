/**
 * @description Utility class for agency member sharing operations
 * @author Sharing Framework
 * @group Sharing Framework
 */
public with sharing class RI_SharingUtility {
    /**
     * @description Wrapper class for agency member sharing maps
     */
    public class AMSharingMapsWrapper {
        /**
         * @description Set of agency member user IDs
         */
        public Set<Id> agencyMembersOfAgency { get; set; }

        /**
         * @description Map of agency member user ID to active status
         */
        public Map<Id, Boolean> isAgencyMemberActiveUser { get; set; }

        /**
         * @description Map of agency member user ID to role
         */
        public Map<Id, String> agencyMemberRoleMap { get; set; }

        /**
         * @description Set of agency member user IDs with manager roles
         */
        public Set<Id> agencyMembersWithManagersRoles { get; set; }

        /**
         * @description Map of sub-producer user ID to producer user ID
         */
        public Map<Id, Id> subProducerProducerIdMap { get; set; }

        /**
         * @description Constructor - initializes all maps and sets
         */
        public AMSharingMapsWrapper() {
            agencyMembersOfAgency = new Set<Id>();
            isAgencyMemberActiveUser = new Map<Id, Boolean>();
            agencyMemberRoleMap = new Map<Id, String>();
            agencyMembersWithManagersRoles = new Set<Id>();
            subProducerProducerIdMap = new Map<Id, Id>();
        }
    }

    /**
     * @description Gets agency-wise sharing maps wrapper for multiple agencies
     * @param agencyIds The set of agency IDs
     * @return Map<Id, AMSharingMapsWrapper> Map of agency ID to sharing maps wrapper
     */
    public static Map<Id, AMSharingMapsWrapper> getAgencyWiseAMSharingMapsWrapper(Set<Id> agencyIds) {
        try {
            Logger.info(
                'RI_SharingUtility.getAgencyWiseAMSharingMapsWrapper() - Retrieving sharing maps for ' +
                    agencyIds.size() +
                    ' agencies'
            );

            Map<Id, AMSharingMapsWrapper> agencyWiseAMSharingMapsWrapper = new Map<Id, AMSharingMapsWrapper>();
            Map<Id, List<Agency_Member__c>> agencyAgencyMembersMap = new Map<Id, List<Agency_Member__c>>();

            // Query agency members for all agencies
            for (Agency_Member__c member : [
                SELECT Agency_Member_Role__c, Primary_Producer__c, User__c, User__r.IsActive, Agency__c
                FROM Agency_Member__c
                WHERE Agency__c IN :agencyIds
                WITH SYSTEM_MODE
            ]) {
                if (!agencyAgencyMembersMap.containsKey(member.Agency__c)) {
                    agencyAgencyMembersMap.put(member.Agency__c, new List<Agency_Member__c>());
                }
                agencyAgencyMembersMap.get(member.Agency__c).add(member);
            }

            // Build sharing maps for each agency
            for (Id agencyId : agencyAgencyMembersMap.keySet()) {
                agencyWiseAMSharingMapsWrapper.put(agencyId, getSharingMaps(agencyAgencyMembersMap.get(agencyId)));
            }

            Logger.info(
                'RI_SharingUtility.getAgencyWiseAMSharingMapsWrapper() - Retrieved sharing maps for ' +
                    agencyWiseAMSharingMapsWrapper.size() +
                    ' agencies'
            );
            return agencyWiseAMSharingMapsWrapper;
        } catch (Exception e) {
            Logger.error(
                'RI_SharingUtility.getAgencyWiseAMSharingMapsWrapper() - Failed to get agency wise sharing maps. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Builds sharing maps from a list of agency members
     * @param agencyMembersList The list of agency members
     * @return AMSharingMapsWrapper The sharing maps wrapper
     */
    public static AMSharingMapsWrapper getSharingMaps(List<Agency_Member__c> agencyMembersList) {
        AMSharingMapsWrapper wrapper = new AMSharingMapsWrapper();

        for (Agency_Member__c agencyMember : agencyMembersList) {
            if (agencyMember.User__c == null) {
                continue;
            }

            wrapper.agencyMembersOfAgency.add(agencyMember.User__c);
            wrapper.agencyMemberRoleMap.put(agencyMember.User__c, agencyMember.Agency_Member_Role__c);
            wrapper.isAgencyMemberActiveUser.put(
                agencyMember.User__c,
                agencyMember.User__r != null && agencyMember.User__r.IsActive == true
            );

            // Track sub-producer to producer mapping
            if (agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER) {
                wrapper.subProducerProducerIdMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
            }

            // Track manager roles
            if (RI_Agency_Member.MANAGER_ROLES.contains(agencyMember.Agency_Member_Role__c)) {
                wrapper.agencyMembersWithManagersRoles.add(agencyMember.User__c);
            }
        }

        return wrapper;
    }

    /**
     * @description Gets active agency members for a specific agency
     * @param agencyId The agency ID
     * @return List<Agency_Member__c> The list of active agency members
     */
    public static List<Agency_Member__c> getAgencyMembersOfAgency(Id agencyId) {
        try {
            List<Agency_Member__c> agencyMembersList = [
                SELECT Agency_Member_Role__c, Primary_Producer__c, User__c, User__r.IsActive
                FROM Agency_Member__c
                WHERE
                    Agency__c = :agencyId
                    AND Agency__r.Agency_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
                WITH SYSTEM_MODE
            ];

            Logger.debug(
                'RI_SharingUtility.getAgencyMembersOfAgency() - Retrieved ' +
                    agencyMembersList.size() +
                    ' active agency members for Agency ID: ' +
                    agencyId
            );
            return agencyMembersList;
        } catch (Exception e) {
            Logger.error(
                'RI_SharingUtility.getAgencyMembersOfAgency() - Failed to get agency members. Agency ID: ' +
                    agencyId +
                    '. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Gets agency member to agency map for a set of owner IDs
     * @param ownerIds The set of owner (user) IDs
     * @return Map<Id, Set<Id>> Map of user ID to set of agency IDs
     */
    public static Map<Id, Set<Id>> getAgencyMemberAgencyMap(Set<Id> ownerIds) {
        try {
            Logger.debug(
                'RI_SharingUtility.getAgencyMemberAgencyMap() - Building agency member map for ' +
                    ownerIds.size() +
                    ' owner IDs'
            );

            Map<Id, Set<Id>> agencyMemberAgencyMap = new Map<Id, Set<Id>>();

            for (AggregateResult result : [
                SELECT User__c, Agency__c
                FROM Agency_Member__c
                WHERE
                    User__c IN :ownerIds
                    AND Agency__r.Agency_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
                WITH SYSTEM_MODE
                GROUP BY User__c, Agency__c
            ]) {
                Id userId = (Id) result.get('User__c');
                Id agencyId = (Id) result.get('Agency__c');

                if (!agencyMemberAgencyMap.containsKey(userId)) {
                    agencyMemberAgencyMap.put(userId, new Set<Id>());
                }
                agencyMemberAgencyMap.get(userId).add(agencyId);
            }

            Logger.debug(
                'RI_SharingUtility.getAgencyMemberAgencyMap() - Built map for ' +
                    agencyMemberAgencyMap.size() +
                    ' users'
            );
            return agencyMemberAgencyMap;
        } catch (Exception e) {
            Logger.error(
                'RI_SharingUtility.getAgencyMemberAgencyMap() - Failed to get agency member agency map. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Gets all unique agency IDs from an agency member agency map
     * @param agencyMemberAgencyMap The map of user ID to set of agency IDs
     * @return Set<Id> The set of all unique agency IDs
     */
    public static Set<Id> getAllAgencyIds(Map<Id, Set<Id>> agencyMemberAgencyMap) {
        Set<Id> allAgencyIds = new Set<Id>();
        for (Set<Id> agencyIds : agencyMemberAgencyMap.values()) {
            allAgencyIds.addAll(agencyIds);
        }
        return allAgencyIds;
    }

    /**
     * @description Gets agency information for a set of agency IDs
     * @param agencyIds The set of agency IDs
     * @return Map<Id, Agency__c> Map of agency ID to agency record
     */
    public static Map<Id, Agency__c> getAgencyInfoForAgencies(Set<Id> agencyIds) {
        try {
            Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>(
                [
                    SELECT Id, Name, Agency_Type__c
                    FROM Agency__c
                    WHERE Id IN :agencyIds
                    WITH SYSTEM_MODE
                ]
            );

            Logger.debug(
                'RI_SharingUtility.getAgencyInfoForAgencies() - Retrieved info for ' +
                    agencyMap.size() +
                    ' agencies out of ' +
                    agencyIds.size() +
                    ' requested'
            );
            return agencyMap;
        } catch (Exception e) {
            Logger.error(
                'RI_SharingUtility.getAgencyInfoForAgencies() - Failed to get agency info. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }
}

@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList')
/**
 * @description Utility class to share Agency Member records with Agency Members
 */
public with sharing class RI_AMSharing_Utility {
    /**
     * @description Wrapper class to hold the sharing maps
     */
    public class AMSharingMapsWrapper {
        /**
         * @description The set of agency members of the agency
         */
        public Set<Id> agencyMembersOfAgency { get; set; }

        /**
         * @description The map of agency members and their active status
         */
        public Map<Id, Boolean> isAgencyMemberActiveUser { get; set; }

        /**
         * @description The map of agency members and their roles
         */
        public Map<Id, String> agencyMemberRoleMap { get; set; }

        /**
         * @description The set of agency members with manager roles
         */
        public Set<Id> agencyMembersWithManagersRoles { get; set; }

        /**
         * @description The map of agency members and their producer IDs
         */
        public Map<Id, Id> subProducerProducerIdMap { get; set; }

        /**
         * @description Constructor to initialize the wrapper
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
     * @description Get the agency wise sharing maps wrapper
     * @param agencyIds The set of agency IDs
     * @return Map<Id, AMSharingMapsWrapper> The map of agency IDs and their sharing maps
     */
    public static Map<Id, AMSharingMapsWrapper> getAgencyWiseAMSharingMapsWrapper(Set<Id> agencyIds) {
        try {
            Logger.info(
                'RI_AMSharing_Utility.getAgencyWiseAMSharingMapsWrapper() - Retrieving sharing maps for ' +
                    agencyIds.size() +
                    ' agencies'
            );
            Map<Id, AMSharingMapsWrapper> agencyWiseAMSharingMapsWrapper = new Map<Id, AMSharingMapsWrapper>();
            Map<Id, List<Agency_Member__c>> agencyAgencyMembersMap = new Map<Id, List<Agency_Member__c>>();

            for (Agency_Member__c member : [
                SELECT Agency_Member_Role__c, Primary_Producer__c, User__c, User__r.IsActive, Agency__c
                FROM Agency_Member__c
                WHERE Agency__c IN :agencyIds
            ]) {
                if (!agencyAgencyMembersMap.containsKey(member.Agency__c)) {
                    agencyAgencyMembersMap.put(member.Agency__c, new List<Agency_Member__c>());
                }
                agencyAgencyMembersMap.get(member.Agency__c).add(member);
            }

            for (Id agencyId : agencyAgencyMembersMap.keySet()) {
                agencyWiseAMSharingMapsWrapper.put(agencyId, getSharingMaps(agencyAgencyMembersMap.get(agencyId)));
            }
            Logger.info(
                'RI_AMSharing_Utility.getAgencyWiseAMSharingMapsWrapper() - Retrieved sharing maps for ' +
                    agencyWiseAMSharingMapsWrapper.size() +
                    ' agencies'
            );
            return agencyWiseAMSharingMapsWrapper;
        } catch (Exception e) {
            Logger.error(
                'RI_AMSharing_Utility.getAgencyWiseAMSharingMapsWrapper() - Failed to get agency wise sharing maps. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Get the sharing maps
     * @param agencyMembersList The list of agency members
     * @return AMSharingMapsWrapper The wrapper with the sharing maps
     */
    public static AMSharingMapsWrapper getSharingMaps(List<Agency_Member__c> agencyMembersList) {
        try {
            AMSharingMapsWrapper wrapper = new AMSharingMapsWrapper();
            for (Agency_Member__c agencyMember : agencyMembersList) {
                if (agencyMember.User__c == null) {
                    Logger.warn(
                        'RI_AMSharing_Utility.getSharingMaps() - Skipping Agency Member with null User__c. Agency Member ID: ' +
                        agencyMember.Id
                    );
                    continue;
                }
                wrapper.agencyMembersOfAgency.add(agencyMember.User__c);
                wrapper.agencyMemberRoleMap.put(agencyMember.User__c, agencyMember.Agency_Member_Role__c);
                wrapper.isAgencyMemberActiveUser.put(agencyMember.User__c, agencyMember.User__r.IsActive);

                if (agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER) {
                    wrapper.subProducerProducerIdMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
                }
                if (RI_Agency_Member.MANAGER_ROLES.contains(agencyMember.Agency_Member_Role__c)) {
                    wrapper.agencyMembersWithManagersRoles.add(agencyMember.User__c);
                }
            }

            return wrapper;
        } catch (Exception e) {
            Logger.error(
                'RI_AMSharing_Utility.getSharingMaps() - Failed to build sharing maps. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Get the agency members of the agency
     * @param agencyId The ID of the agency
     * @return List<Agency_Member__c> The list of agency members
     */
    public static List<Agency_Member__c> getAgencyMembersOfAgency(Id agencyId) {
        try {
            List<Agency_Member__c> agencyMembersList = [
                SELECT Agency_Member_Role__c, Primary_Producer__c, User__c, User__r.IsActive
                FROM Agency_Member__c
                WHERE
                    Agency__c = :agencyId
                    AND Agency__r.Agency_Status__c = :RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
            ];
            Logger.debug(
                'RI_AMSharing_Utility.getAgencyMembersOfAgency() - Retrieved ' +
                    agencyMembersList.size() +
                    ' active agency members for Agency ID: ' +
                    agencyId
            );
            return agencyMembersList;
        } catch (Exception e) {
            Logger.error(
                'RI_AMSharing_Utility.getAgencyMembersOfAgency() - Failed to get agency members. Agency ID: ' +
                    agencyId +
                    '. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Get the agency member agency map
     * @param ownerIds The set of owner IDs
     * @return Map<Id, Set<Id>> The map of owner IDs and their agency IDs
     */
    public static Map<Id, Set<Id>> getAgencyMemberAgencyMap(Set<Id> ownerIds) {
        try {
            Logger.debug(
                'RI_AMSharing_Utility.getAgencyMemberAgencyMap() - Building agency member map for ' +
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
                GROUP BY User__c, Agency__c
            ]) {
                if (!agencyMemberAgencyMap.containsKey((Id) result.get('User__c'))) {
                    agencyMemberAgencyMap.put((Id) result.get('User__c'), new Set<Id>());
                }
                agencyMemberAgencyMap.get((Id) result.get('User__c')).add((Id) result.get('Agency__c'));
            }

            Logger.debug(
                'RI_AMSharing_Utility.getAgencyMemberAgencyMap() - Built map for ' +
                    agencyMemberAgencyMap.size() +
                    ' users'
            );
            return agencyMemberAgencyMap;
        } catch (Exception e) {
            Logger.error(
                'RI_AMSharing_Utility.getAgencyMemberAgencyMap() - Failed to get agency member agency map. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Get all agency IDs
     * @param agencyMemberAgencyMap The map of agency member agency map
     * @return Set<Id> The set of all agency IDs
     */
    public static Set<Id> getAllAgencyIds(Map<Id, Set<Id>> agencyMemberAgencyMap) {
        Set<Id> allAgencyIds = new Set<Id>();
        for (Set<Id> agencyIds : agencyMemberAgencyMap.values()) {
            allAgencyIds.addAll(agencyIds);
        }
        return allAgencyIds;
    }

    /**
     * @description Get the agency info for the agencies
     * @param agencyIds The set of agency IDs
     * @return Map<Id, Agency__c> The map of agency IDs and their info
     */
    public static Map<Id, Agency__c> getAgencyInfoForAgencies(Set<Id> agencyIds) {
        try {
            Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>(
                [SELECT Id, Name, Agency_Type__c FROM Agency__c WHERE Id IN :agencyIds]
            );
            Logger.debug(
                'RI_AMSharing_Utility.getAgencyInfoForAgencies() - Retrieved info for ' +
                    agencyMap.size() +
                    ' agencies out of ' +
                    agencyIds.size() +
                    ' requested'
            );
            return agencyMap;
        } catch (Exception e) {
            Logger.error(
                'RI_AMSharing_Utility.getAgencyInfoForAgencies() - Failed to get agency info. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }
}

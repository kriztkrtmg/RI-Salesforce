/**
 * @description AuraEnabled facade returning admin-configured Lifecycle_Stage_Mapping__c
 *              rows in a denormalized, client-friendly DTO shape. Consumed by the
 *              ri_LifecycleAutomationShared LWC bundle to populate the drawer's
 *              auto-filter prefix and the dashboard's anchor-date label/direction.
 *              See ARCHITECTURE.md and SOW Section 3.
 * @author      Kishan
 * @date        2026-05-05
 */
public with sharing class RI_LifecycleStageMappingController {
    /**
     * @description Returns every active mapping row in DTO form. Cacheable — admin edits
     *              to mappings require a page reload to surface (acceptable for an
     *              admin-config object).
     */
    @AuraEnabled(cacheable=true)
    public static List<LifecycleMappingDTO> getLifecycleMappings() {
        List<LifecycleMappingDTO> dtos = new List<LifecycleMappingDTO>();
        for (Lifecycle_Stage_Mapping__c row : RI_LifecycleStageMappingSelector.getActiveMappings()) {
            dtos.add(toDto(row));
        }
        return dtos;
    }

    /**
     * @description Maps a single row to its DTO representation. Composes the auto-filter
     *              where clause from Record_Type_Filter__c and Status_Filter__c, and
     *              pre-computes the direction label so consumers don't repeat the work.
     */
    private static LifecycleMappingDTO toDto(Lifecycle_Stage_Mapping__c row) {
        LifecycleMappingDTO dto = new LifecycleMappingDTO();
        dto.mappingKey = row.Mapping_Key__c;
        dto.lifecycleStage = row.Lifecycle_Stage__c;
        dto.period = row.Period__c;
        dto.subMenu = row.Sub_Menu__c;
        dto.targetObject = row.Target_Object__c;
        dto.anchorDateField = row.Anchor_Date_Field__c;
        dto.anchorDateLabel = row.Anchor_Date_Label__c;
        dto.direction = row.Direction__c;
        dto.whereClause = composeWhereClause(row.Record_Type_Filter__c, row.Status_Filter__c);
        dto.directionLabel = composeDirectionLabel(row.Direction__c, row.Anchor_Date_Label__c);
        return dto;
    }

    private static String composeWhereClause(String recordTypeFilter, String statusFilter) {
        Boolean hasRt = String.isNotBlank(recordTypeFilter);
        Boolean hasStatus = String.isNotBlank(statusFilter);
        if (hasRt && hasStatus) {
            return '(' + recordTypeFilter.trim() + ') AND (' + statusFilter.trim() + ')';
        }
        if (hasRt) {
            return recordTypeFilter.trim();
        }
        if (hasStatus) {
            return statusFilter.trim();
        }
        return '';
    }

    private static String composeDirectionLabel(String direction, String anchorDateLabel) {
        if (String.isBlank(direction) || String.isBlank(anchorDateLabel)) {
            return '';
        }
        return direction + ' ' + anchorDateLabel;
    }

    /**
     * @description DTO shipped to the LWC layer. Field order matches alphabetical for
     *              easier diffing of serialized JSON.
     */
    public class LifecycleMappingDTO {
        @AuraEnabled
        public String anchorDateField;
        @AuraEnabled
        public String anchorDateLabel;
        @AuraEnabled
        public String direction;
        @AuraEnabled
        public String directionLabel;
        @AuraEnabled
        public String lifecycleStage;
        @AuraEnabled
        public String mappingKey;
        @AuraEnabled
        public String period;
        @AuraEnabled
        public String subMenu;
        @AuraEnabled
        public String targetObject;
        @AuraEnabled
        public String whereClause;
    }
}

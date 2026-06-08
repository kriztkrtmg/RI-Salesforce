/**
 * @description Merges Field History rows from Communication/Email/SMS/Task automation
 *              objects with synthesized Created/Step-Added entries into a single timeline.
 *              Read-only audit feed for the Automation Builder.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_AutomationAuditLogHelper {
    private static final String REC_COMM = 'Communication Automation';
    private static final String REC_EMAIL = 'Email Step';
    private static final String REC_SMS = 'SMS Step';
    private static final String REC_TASK = 'Task Step';

    private static final String ACTION_CREATED = 'Created';
    private static final String ACTION_STEP_ADDED = 'Step Added';
    private static final String ACTION_ACTIVATED = 'Activated';
    private static final String ACTION_DEACTIVATED = 'Deactivated';
    private static final String ACTION_UPDATED = 'Updated';

    private static final Integer DEFAULT_MAX_RECORDS = 500;
    private static final Integer HARD_MAX_RECORDS = 2000;

    public class AuditLogEntry {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String recordId;
        @AuraEnabled
        public String recordType;
        @AuraEnabled
        public String actionType;
        @AuraEnabled
        public String fieldApiName;
        @AuraEnabled
        public String fieldLabel;
        @AuraEnabled
        public String oldValue;
        @AuraEnabled
        public String newValue;
        @AuraEnabled
        public String summary;
        @AuraEnabled
        public Id userId;
        @AuraEnabled
        public String userName;
        @AuraEnabled
        public Datetime occurredAt;
    }

    public class AuditLogResult {
        @AuraEnabled
        public List<AuditLogEntry> entries;
        @AuraEnabled
        public Boolean truncated;

        public AuditLogResult() {
            this.entries = new List<AuditLogEntry>();
            this.truncated = false;
        }
    }

    public class UserOption {
        @AuraEnabled
        public Id id;
        @AuraEnabled
        public String name;
    }

    public static AuditLogResult loadAuditLog(
        String automationId,
        Datetime startDate,
        Datetime endDate,
        String userId,
        Integer maxRecords
    ) {
        AuditLogResult result = new AuditLogResult();
        if (String.isBlank(automationId) || !RI_CommAutomationUserPermissions.isSystemAdministrator()) {
            return result;
        }

        Integer effectiveMax = (maxRecords == null ||
            maxRecords <= 0)
            ? DEFAULT_MAX_RECORDS
            : Math.min(maxRecords, HARD_MAX_RECORDS);

        Id userFilterId;
        if (String.isNotBlank(userId)) {
            try {
                userFilterId = Id.valueOf(userId);
            } catch (Exception ignored) {
                userFilterId = null;
            }
        }

        List<AuditLogEntry> all = new List<AuditLogEntry>();
        all.addAll(buildParentCreateAndHistory(automationId));
        all.addAll(
            buildChildCreateAndHistory(automationId, 'Email_Automation__c', 'Email_Automation__History', REC_EMAIL)
        );
        all.addAll(buildChildCreateAndHistory(automationId, 'SMS_Automation__c', 'SMS_Automation__History', REC_SMS));
        all.addAll(
            buildChildCreateAndHistory(automationId, 'Task_Automation__c', 'Task_Automation__History', REC_TASK)
        );

        List<AuditLogEntry> filtered = new List<AuditLogEntry>();
        for (AuditLogEntry entry : all) {
            if (startDate != null && entry.occurredAt < startDate) {
                continue;
            }
            if (endDate != null && entry.occurredAt > endDate) {
                continue;
            }
            if (userFilterId != null && entry.userId != userFilterId) {
                continue;
            }
            filtered.add(entry);
        }

        filtered.sort(new EntryDescComparator());

        if (filtered.size() > effectiveMax) {
            result.truncated = true;
            for (Integer i = 0; i < effectiveMax; i++) {
                result.entries.add(filtered[i]);
            }
        } else {
            result.entries = filtered;
        }
        return result;
    }

    public static List<UserOption> loadUsers(String automationId) {
        List<UserOption> options = new List<UserOption>();
        if (String.isBlank(automationId) || !RI_CommAutomationUserPermissions.isSystemAdministrator()) {
            return options;
        }

        Set<Id> userIds = new Set<Id>();

        Communication_Automation__c parent = getParent(automationId);
        if (parent != null && parent.CreatedById != null) {
            userIds.add(parent.CreatedById);
        }

        for (Communication_Automation__History row : [
            SELECT CreatedById
            FROM Communication_Automation__History
            WHERE ParentId = :automationId
        ]) {
            if (row.CreatedById != null) {
                userIds.add(row.CreatedById);
            }
        }

        Set<Id> emailIds = collectChildIds(automationId, 'Email_Automation__c');
        Set<Id> smsIds = collectChildIds(automationId, 'SMS_Automation__c');
        Set<Id> taskIds = collectChildIds(automationId, 'Task_Automation__c');

        userIds.addAll(collectChildCreatedByIds('Email_Automation__c', emailIds));
        userIds.addAll(collectChildCreatedByIds('SMS_Automation__c', smsIds));
        userIds.addAll(collectChildCreatedByIds('Task_Automation__c', taskIds));

        userIds.addAll(collectHistoryCreatedByIds('Email_Automation__History', emailIds));
        userIds.addAll(collectHistoryCreatedByIds('SMS_Automation__History', smsIds));
        userIds.addAll(collectHistoryCreatedByIds('Task_Automation__History', taskIds));

        if (userIds.isEmpty()) {
            return options;
        }

        for (User u : [SELECT Id, Name FROM User WHERE Id IN :userIds ORDER BY Name]) {
            UserOption opt = new UserOption();
            opt.id = u.Id;
            opt.name = u.Name;
            options.add(opt);
        }
        return options;
    }

    private static List<AuditLogEntry> buildParentCreateAndHistory(String automationId) {
        List<AuditLogEntry> rows = new List<AuditLogEntry>();

        Communication_Automation__c parent = getParent(automationId);
        if (parent == null) {
            return rows;
        }

        AuditLogEntry created = new AuditLogEntry();
        created.id = 'create-' + parent.Id;
        created.recordId = parent.Id;
        created.recordType = REC_COMM;
        created.actionType = ACTION_CREATED;
        created.userId = parent.CreatedById;
        created.userName = parent.CreatedBy != null ? parent.CreatedBy.Name : '';
        created.occurredAt = parent.CreatedDate;
        created.summary = 'Automation "' + (parent.Name == null ? '' : parent.Name) + '" created';
        rows.add(created);

        Map<String, String> parentLabels = describeLabels('Communication_Automation__c');

        for (Communication_Automation__History h : [
            SELECT Id, ParentId, Field, OldValue, NewValue, CreatedDate, CreatedById, CreatedBy.Name
            FROM Communication_Automation__History
            WHERE ParentId = :automationId
            ORDER BY CreatedDate DESC
        ]) {
            AuditLogEntry entry = buildHistoryEntry(h, REC_COMM, parentLabels, true);
            if (entry != null) {
                rows.add(entry);
            }
        }
        return rows;
    }

    private static List<AuditLogEntry> buildChildCreateAndHistory(
        String automationId,
        String childObjectApi,
        String historyObjectApi,
        String recordTypeLabel
    ) {
        List<AuditLogEntry> rows = new List<AuditLogEntry>();

        List<SObject> children = Database.query(
            'SELECT Id, Name, CreatedDate, CreatedById, CreatedBy.Name ' +
                'FROM ' +
                String.escapeSingleQuotes(childObjectApi) +
                ' WHERE Communication_Automation__c = :automationId'
        );

        Set<Id> childIds = new Set<Id>();
        for (SObject c : children) {
            childIds.add((Id) c.get('Id'));

            AuditLogEntry added = new AuditLogEntry();
            added.id = 'create-' + (Id) c.get('Id');
            added.recordId = (Id) c.get('Id');
            added.recordType = recordTypeLabel;
            added.actionType = ACTION_STEP_ADDED;
            added.userId = (Id) c.get('CreatedById');
            SObject createdBy = c.getSObject('CreatedBy');
            added.userName = createdBy != null ? (String) createdBy.get('Name') : '';
            added.occurredAt = (Datetime) c.get('CreatedDate');
            added.summary = recordTypeLabel + ' added';
            rows.add(added);
        }

        if (childIds.isEmpty()) {
            return rows;
        }

        Map<String, String> childLabels = describeLabels(childObjectApi);

        String historyQuery =
            'SELECT Id, ParentId, Field, OldValue, NewValue, CreatedDate, CreatedById, CreatedBy.Name ' +
            'FROM ' +
            String.escapeSingleQuotes(historyObjectApi) +
            ' WHERE ParentId IN :childIds' +
            ' ORDER BY CreatedDate DESC';

        List<SObject> histories = Database.query(historyQuery);
        for (SObject h : histories) {
            AuditLogEntry entry = buildHistoryEntryFromSObject(h, recordTypeLabel, childLabels, false);
            if (entry != null) {
                rows.add(entry);
            }
        }
        return rows;
    }

    private static AuditLogEntry buildHistoryEntry(
        Communication_Automation__History h,
        String recordTypeLabel,
        Map<String, String> fieldLabels,
        Boolean isActiveEligible
    ) {
        return buildHistoryEntryCommon(
            h.Id,
            h.ParentId,
            h.Field,
            h.OldValue,
            h.NewValue,
            h.CreatedDate,
            h.CreatedById,
            h.CreatedBy != null ? h.CreatedBy.Name : '',
            recordTypeLabel,
            fieldLabels,
            isActiveEligible
        );
    }

    private static AuditLogEntry buildHistoryEntryFromSObject(
        SObject h,
        String recordTypeLabel,
        Map<String, String> fieldLabels,
        Boolean isActiveEligible
    ) {
        SObject createdBy = h.getSObject('CreatedBy');
        return buildHistoryEntryCommon(
            (Id) h.get('Id'),
            (Id) h.get('ParentId'),
            (String) h.get('Field'),
            h.get('OldValue'),
            h.get('NewValue'),
            (Datetime) h.get('CreatedDate'),
            (Id) h.get('CreatedById'),
            createdBy != null ? (String) createdBy.get('Name') : '',
            recordTypeLabel,
            fieldLabels,
            isActiveEligible
        );
    }

    private static AuditLogEntry buildHistoryEntryCommon(
        Id historyId,
        Id parentId,
        String fieldApiName,
        Object oldValueRaw,
        Object newValueRaw,
        Datetime occurredAt,
        Id userId,
        String userName,
        String recordTypeLabel,
        Map<String, String> fieldLabels,
        Boolean isActiveEligible
    ) {
        if (String.isBlank(fieldApiName)) {
            return null;
        }
        // Ignore synthetic system rows; we handle Created via CreatedDate ourselves.
        String lowered = fieldApiName.toLowerCase();
        if (lowered == 'created' || lowered == 'feedevent' || lowered == 'recordtype') {
            return null;
        }

        AuditLogEntry entry = new AuditLogEntry();
        entry.id = historyId;
        entry.recordId = parentId;
        entry.recordType = recordTypeLabel;
        entry.fieldApiName = fieldApiName;
        entry.fieldLabel = fieldLabels.containsKey(fieldApiName)
            ? fieldLabels.get(fieldApiName)
            : prettifyFieldName(fieldApiName);
        entry.occurredAt = occurredAt;
        entry.userId = userId;
        entry.userName = userName == null ? '' : userName;

        String oldStr = stringifyValue(oldValueRaw);
        String newStr = stringifyValue(newValueRaw);

        Boolean isIsActiveChange = isActiveEligible && fieldApiName == 'Is_Active__c';
        if (isIsActiveChange) {
            Boolean newBool = parseBoolean(newValueRaw);
            entry.actionType = newBool ? ACTION_ACTIVATED : ACTION_DEACTIVATED;
            entry.oldValue = oldStr;
            entry.newValue = newStr;
            entry.summary = entry.actionType;
        } else {
            entry.actionType = ACTION_UPDATED;
            entry.oldValue = oldStr;
            entry.newValue = newStr;
            if (oldStr == null && newStr == null) {
                entry.summary = entry.fieldLabel + ' updated (long-text change)';
            } else {
                entry.summary =
                    entry.fieldLabel +
                    ': ' +
                    (oldStr == null || oldStr == '' ? '∅' : oldStr) +
                    ' → ' +
                    (newStr == null || newStr == '' ? '∅' : newStr);
            }
        }
        return entry;
    }

    private static Communication_Automation__c getParent(String automationId) {
        List<Communication_Automation__c> parents = [
            SELECT Id, Name, CreatedDate, CreatedById, CreatedBy.Name
            FROM Communication_Automation__c
            WHERE Id = :automationId
            LIMIT 1
        ];
        return parents.isEmpty() ? null : parents[0];
    }

    private static Set<Id> collectChildIds(String automationId, String childObjectApi) {
        Set<Id> ids = new Set<Id>();
        List<SObject> rows = Database.query(
            'SELECT Id FROM ' +
                String.escapeSingleQuotes(childObjectApi) +
                ' WHERE Communication_Automation__c = :automationId'
        );
        for (SObject row : rows) {
            ids.add((Id) row.get('Id'));
        }
        return ids;
    }

    private static Set<Id> collectChildCreatedByIds(String childObjectApi, Set<Id> childIds) {
        Set<Id> users = new Set<Id>();
        if (childIds == null || childIds.isEmpty()) {
            return users;
        }
        List<SObject> rows = Database.query(
            'SELECT CreatedById FROM ' + String.escapeSingleQuotes(childObjectApi) + ' WHERE Id IN :childIds'
        );
        for (SObject row : rows) {
            Id createdById = (Id) row.get('CreatedById');
            if (createdById != null) {
                users.add(createdById);
            }
        }
        return users;
    }

    private static Set<Id> collectHistoryCreatedByIds(String historyObjectApi, Set<Id> childIds) {
        Set<Id> users = new Set<Id>();
        if (childIds == null || childIds.isEmpty()) {
            return users;
        }
        List<SObject> rows = Database.query(
            'SELECT CreatedById FROM ' + String.escapeSingleQuotes(historyObjectApi) + ' WHERE ParentId IN :childIds'
        );
        for (SObject row : rows) {
            Id createdById = (Id) row.get('CreatedById');
            if (createdById != null) {
                users.add(createdById);
            }
        }
        return users;
    }

    private static Map<String, String> describeLabels(String objectApi) {
        Map<String, String> labels = new Map<String, String>();
        Schema.SObjectType t = Schema.getGlobalDescribe().get(objectApi);
        if (t == null) {
            return labels;
        }
        Map<String, Schema.SObjectField> fields = t.getDescribe().fields.getMap();
        for (String key : fields.keySet()) {
            Schema.DescribeFieldResult d = fields.get(key).getDescribe();
            labels.put(d.getName(), d.getLabel());
        }
        return labels;
    }

    private static String stringifyValue(Object raw) {
        if (raw == null) {
            return null;
        }
        if (raw instanceof Datetime) {
            return ((Datetime) raw).format();
        }
        if (raw instanceof Date) {
            return ((Date) raw).format();
        }
        if (raw instanceof Boolean) {
            return ((Boolean) raw) ? 'true' : 'false';
        }
        return String.valueOf(raw);
    }

    private static Boolean parseBoolean(Object raw) {
        if (raw == null) {
            return false;
        }
        if (raw instanceof Boolean) {
            return (Boolean) raw;
        }
        String s = String.valueOf(raw).toLowerCase();
        return s == 'true' || s == '1';
    }

    private static String prettifyFieldName(String apiName) {
        if (String.isBlank(apiName)) {
            return '';
        }
        String stripped = apiName.endsWith('__c') ? apiName.substring(0, apiName.length() - 3) : apiName;
        return stripped.replace('_', ' ');
    }

    private class EntryDescComparator implements Comparator<AuditLogEntry> {
        public Integer compare(AuditLogEntry a, AuditLogEntry b) {
            if (a.occurredAt == null && b.occurredAt == null) {
                return 0;
            }
            if (a.occurredAt == null) {
                return 1;
            }
            if (b.occurredAt == null) {
                return -1;
            }
            if (a.occurredAt > b.occurredAt) {
                return -1;
            }
            if (a.occurredAt < b.occurredAt) {
                return 1;
            }
            return 0;
        }
    }
}

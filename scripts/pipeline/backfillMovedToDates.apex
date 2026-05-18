// One-time backfill for Bug #22.
// Derives Date_Moved_To_Quoting__c / Date_Moved_To_Pending__c from VRNA__Policy__History
// rows where Field='VRNA__Status__c' and NewValue IN ('Quoting','Pending').
// For each (policy, target_status) pair, the MAX(CreatedDate) is used (most recent transition).
// Records with no qualifying history row are intentionally left null.

List<VRNA__Policy__History> historyRows = [
    SELECT ParentId, Field, NewValue, CreatedDate
    FROM VRNA__Policy__History
    WHERE Field = 'VRNA__Status__c'
    ORDER BY CreatedDate DESC
];

// Map<policyId+status, maxCreatedDate>
Map<String, DateTime> maxDates = new Map<String, DateTime>();

for (VRNA__Policy__History hr : historyRows) {
    String newVal = (String) hr.NewValue;
    if (newVal != 'Quoting' && newVal != 'Pending') {
        continue;
    }

    String key = hr.ParentId + '|' + newVal;
    if (!maxDates.containsKey(key)) {
        maxDates.put(key, hr.CreatedDate);
    }
}

Map<Id, VRNA__Policy__c> updates = new Map<Id, VRNA__Policy__c>();

for (String key : maxDates.keySet()) {
    String[] parts = key.split('\\|');
    Id pid = (Id) parts[0];
    String status = parts[1];
    DateTime moveDateTime = maxDates.get(key);
    Date moveDate = moveDateTime.date();

    VRNA__Policy__c p = updates.containsKey(pid)
        ? updates.get(pid)
        : new VRNA__Policy__c(Id = pid);

    if (status == 'Quoting') {
        p.Date_Moved_To_Quoting__c = moveDate;
    } else if (status == 'Pending') {
        p.Date_Moved_To_Pending__c = moveDate;
    }
    updates.put(pid, p);
}

update updates.values();
System.debug('Backfilled ' + updates.size() + ' policies from ' + historyRows.size() + ' history rows.');

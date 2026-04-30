public with sharing class RI_CommissionSyncController {
    @TestVisible
    private static final String LOCK_KEY = 'local.partition1.commissionSyncLock';

    @TestVisible
    private static final Integer COOLDOWN_SECONDS = 900;

    private static final String FUNCTION_NAME = 'CommissionDisbursement';

    @AuraEnabled(cacheable=false)
    public static SyncStatus getSyncStatus() {
        return buildStatus(readLock());
    }

    @AuraEnabled
    public static TriggerResult triggerCommissionSync() {
        LockEntry existing = readLock();
        if (existing != null) {
            throw new AuraHandledException(buildLockedMessage(existing));
        }

        RI_AwsLambdaService.InvokeResult invokeResult;
        try {
            invokeResult = RI_AwsLambdaService.invoke(FUNCTION_NAME, new Map<String, Object>());
        } catch (Exception e) {
            Logger.error('Commission sync invocation failed: ' + e.getMessage(), e);
            Logger.saveLog();
            throw new AuraHandledException('Commission sync failed: ' + e.getMessage());
        }

        if (invokeResult == null || !invokeResult.success) {
            String reason = invokeResult == null ? 'No response received.' : invokeResult.errorMessage;
            throw new AuraHandledException('Commission sync could not be started. ' + reason);
        }

        LockEntry entry = new LockEntry();
        entry.userId = UserInfo.getUserId();
        entry.userName = UserInfo.getName();
        entry.triggeredAtMs = System.now().getTime();
        writeLock(entry);

        TriggerResult result = new TriggerResult();
        result.success = true;
        result.cooldownSeconds = COOLDOWN_SECONDS;
        result.message = 'Commission sync has been triggered. You will receive an email when it completes.';
        return result;
    }

    private static LockEntry readLock() {
        try {
            if (Cache.Org.contains(LOCK_KEY)) {
                Object raw = Cache.Org.get(LOCK_KEY);
                if (raw instanceof String) {
                    return (LockEntry) JSON.deserialize((String) raw, LockEntry.class);
                }
            }
        } catch (Exception e) {
            Logger.warn('Failed to read commission sync lock: ' + e.getMessage());
        }
        return null;
    }

    private static void writeLock(LockEntry entry) {
        try {
            Cache.Org.put(LOCK_KEY, JSON.serialize(entry), COOLDOWN_SECONDS);
        } catch (Exception e) {
            // If Platform Cache isn't allocated, we log and continue — the sync still fired.
            // Repeated clicks would go through, but that's preferable to blocking the happy path.
            Logger.warn('Failed to set commission sync lock: ' + e.getMessage());
        }
    }

    private static SyncStatus buildStatus(LockEntry entry) {
        SyncStatus status = new SyncStatus();
        if (entry == null) {
            status.locked = false;
            status.remainingSeconds = 0;
            return status;
        }
        Long nowMs = System.now().getTime();
        Long elapsedSec = (nowMs - entry.triggeredAtMs) / 1000;
        Long remaining = COOLDOWN_SECONDS - elapsedSec;
        status.locked = remaining > 0;
        status.remainingSeconds = remaining > 0 ? remaining : 0;
        status.lastTriggeredAt = Datetime.newInstance(entry.triggeredAtMs);
        status.lastTriggeredByUserName = entry.userName;
        return status;
    }

    private static String buildLockedMessage(LockEntry entry) {
        Long remaining = COOLDOWN_SECONDS - ((System.now().getTime() - entry.triggeredAtMs) / 1000);
        Long minutesLong = (remaining + 59) / 60;
        Integer minutes = minutesLong < 1 ? 1 : minutesLong.intValue();
        return 'Commission sync was already triggered by ' +
            entry.userName +
            '. Please try again in ' +
            minutes +
            ' minute' +
            (minutes == 1 ? '' : 's') +
            '.';
    }

    public class TriggerResult {
        @AuraEnabled
        public Boolean success;
        @AuraEnabled
        public Integer cooldownSeconds;
        @AuraEnabled
        public String message;
    }

    public class SyncStatus {
        @AuraEnabled
        public Boolean locked;
        @AuraEnabled
        public Long remainingSeconds;
        @AuraEnabled
        public Datetime lastTriggeredAt;
        @AuraEnabled
        public String lastTriggeredByUserName;
    }

    private class LockEntry {
        public Id userId;
        public String userName;
        public Long triggeredAtMs;
    }
}

/**
 * @description       : Factory class to manage execution of trigger handlers.
 * @author            : Ranjan Koirala
 * @group             :
 * @last modified on  : 07-17-2025
 * @last modified by  : Ranjan Koirala
 **/

public class TF_TriggerHandlerFactory {
    /**
     * @description Map to store trigger context handlers
     */
    private static final Map<String, TriggerHandler> TRIGGER_HANDLERS = new Map<String, TriggerHandler>{
        'BEFORE_INSERT' => new BeforeInsertHandler(),
        'BEFORE_UPDATE' => new BeforeUpdateHandler(),
        // 'BEFORE_DELETE' => new BeforeDeleteHandler(),
        'AFTER_INSERT' => new AfterInsertHandler(),
        'AFTER_UPDATE' => new AfterUpdateHandler()
        // 'AFTER_DELETE' => new AfterDeleteHandler()
        // 'AFTER_UNDELETE' => new AfterUndeleteHandler()
    };

    /**
     * @description Executes the provided trigger handler based on the current trigger context.
     * @param handler Instance of RI_TriggerHandlerInterface to execute.
     */
    public static void execute(TF_TriggerHandlerInterface handler) {
        if (handler == null || !handler.shouldExecute()) {
            return;
        }

        String contextKey = buildContextKey();
        TriggerHandler triggerHandler = TRIGGER_HANDLERS.get(contextKey);

        if (triggerHandler != null) {
            triggerHandler.execute(handler);
        }
    }

    /**
     * @description Builds the context key based on current trigger state.
     * @return String key for the current trigger context.
     */
    private static String buildContextKey() {
        String prefix = Trigger.isBefore ? 'BEFORE_' : Trigger.isAfter ? 'AFTER_' : '';
        String operation = Trigger.isInsert
            ? 'INSERT'
            : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : Trigger.isUndelete ? 'UNDELETE' : '';
        return prefix + operation;
    }

    /**
     * @description Abstract base class for trigger handlers
     */
    private abstract class TriggerHandler {
        abstract void execute(TF_TriggerHandlerInterface handler);
    }

    /**
     * @description Concrete handler implementations for before insert
     */
    private class BeforeInsertHandler extends TriggerHandler {
        override void execute(TF_TriggerHandlerInterface handler) {
            handler.beforeInsert(Trigger.new);
        }
    }

    /**
     * @description Concrete handler implementations for before update
     */
    private class BeforeUpdateHandler extends TriggerHandler {
        override void execute(TF_TriggerHandlerInterface handler) {
            handler.beforeUpdate(Trigger.new, Trigger.oldMap);
        }
    }

    /**
     * @description Concrete handler implementations for before delete
     */
    // private class BeforeDeleteHandler extends TriggerHandler {
    //     override void execute(TF_TriggerHandlerInterface handler) {
    //         handler.beforeDelete(Trigger.old);
    //     }
    // }

    /**
     * @description Concrete handler implementations for after insert
     */
    private class AfterInsertHandler extends TriggerHandler {
        override void execute(TF_TriggerHandlerInterface handler) {
            handler.afterInsert(Trigger.new);
        }
    }

    /**
     * @description Concrete handler implementations for after update
     */
    private class AfterUpdateHandler extends TriggerHandler {
        override void execute(TF_TriggerHandlerInterface handler) {
            handler.afterUpdate(Trigger.new, Trigger.oldMap);
        }
    }

    /**
     * @description Concrete handler implementations for after delete
     */
    // private class AfterDeleteHandler extends TriggerHandler {
    //     override void execute(TF_TriggerHandlerInterface handler) {
    //         handler.afterDelete(Trigger.old);
    //     }
    // }

    /**
     * @description Concrete handler implementations for after undelete
     */
    // private class AfterUndeleteHandler extends TriggerHandler {
    //     override void execute(TF_TriggerHandlerInterface handler) {
    //         handler.afterUndelete(Trigger.new);
    //     }
    // }
}

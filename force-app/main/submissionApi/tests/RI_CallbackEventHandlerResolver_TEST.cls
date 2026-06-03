@IsTest
private class RI_CallbackEventHandlerResolver_TEST {
    private static RI_Callback_Event_Handler__mdt row(String eventType, String handlerClass, Boolean active) {
        return new RI_Callback_Event_Handler__mdt(
            DeveloperName = eventType.replace('.', '_'),
            MasterLabel = eventType,
            Event_Type__c = eventType,
            Handler_Class__c = handlerClass,
            Active__c = active
        );
    }

    @IsTest
    static void resolvesActiveMappingToHandlerInstance() {
        RI_CallbackEventHandlerResolver.overrideCache(
            new Map<String, RI_Callback_Event_Handler__mdt>{
                RI_CallbackEvents.SUBMISSION_CREATED => row(
                    RI_CallbackEvents.SUBMISSION_CREATED,
                    'RI_SubmissionCreateCallbackHandler',
                    true
                )
            }
        );
        RI_CallbackEventHandler handler = RI_CallbackEventHandlerResolver.resolve(RI_CallbackEvents.SUBMISSION_CREATED);
        System.assertNotEquals(null, handler, 'active mapping should resolve');
        System.assert(
            handler instanceof RI_SubmissionCreateCallbackHandler,
            'resolved instance should be the configured class'
        );
    }

    @IsTest
    static void lookupIsCaseInsensitive() {
        RI_CallbackEventHandlerResolver.overrideCache(
            new Map<String, RI_Callback_Event_Handler__mdt>{
                RI_CallbackEvents.SUBMISSION_CREATED => row(
                    RI_CallbackEvents.SUBMISSION_CREATED,
                    'RI_SubmissionCreateCallbackHandler',
                    true
                )
            }
        );
        // Caller can pass any case; the resolver uppercases the key.
        System.assertNotEquals(null, RI_CallbackEventHandlerResolver.resolve('submission.created'));
        System.assertNotEquals(null, RI_CallbackEventHandlerResolver.resolve('Submission.Created'));
    }

    @IsTest
    static void inactiveMappingReturnsNull() {
        RI_CallbackEventHandlerResolver.overrideCache(
            new Map<String, RI_Callback_Event_Handler__mdt>{
                RI_CallbackEvents.SUBMISSION_CREATED => row(
                    RI_CallbackEvents.SUBMISSION_CREATED,
                    'RI_SubmissionCreateCallbackHandler',
                    false
                )
            }
        );
        System.assertEquals(null, RI_CallbackEventHandlerResolver.resolve(RI_CallbackEvents.SUBMISSION_CREATED));
    }

    @IsTest
    static void missingMappingReturnsNull() {
        RI_CallbackEventHandlerResolver.overrideCache(new Map<String, RI_Callback_Event_Handler__mdt>());
        System.assertEquals(null, RI_CallbackEventHandlerResolver.resolve(RI_CallbackEvents.SUBMISSION_CREATED));
    }

    @IsTest
    static void blankInputReturnsNull() {
        RI_CallbackEventHandlerResolver.overrideCache(
            new Map<String, RI_Callback_Event_Handler__mdt>{
                RI_CallbackEvents.SUBMISSION_CREATED => row(
                    RI_CallbackEvents.SUBMISSION_CREATED,
                    'RI_SubmissionCreateCallbackHandler',
                    true
                )
            }
        );
        System.assertEquals(null, RI_CallbackEventHandlerResolver.resolve(null));
        System.assertEquals(null, RI_CallbackEventHandlerResolver.resolve(''));
        System.assertEquals(null, RI_CallbackEventHandlerResolver.resolve('   '));
    }

    @IsTest
    static void unknownClassReturnsNull() {
        // Type.forName returns null for a missing class; the resolver swallows
        // the resulting null instead of throwing.
        RI_CallbackEventHandlerResolver.overrideCache(
            new Map<String, RI_Callback_Event_Handler__mdt>{
                'BOGUS.EVENT' => row('BOGUS.EVENT', 'RI_ThisClassDoesNotExist', true)
            }
        );
        System.assertEquals(null, RI_CallbackEventHandlerResolver.resolve('BOGUS.EVENT'));
    }

    @IsTest
    static void primeCacheLoadsFromDeployedMetadata() {
        // No overrideCache — exercises the SOQL primeCache() branch against
        // the RI_Callback_Event_Handler__mdt rows deployed alongside this
        // test (Submission_Create / Update / Delete). Coverage for the
        // SOQL path that production code actually runs.
        RI_CallbackEventHandler h = RI_CallbackEventHandlerResolver.resolve(RI_CallbackEvents.SUBMISSION_CREATED);
        System.assertNotEquals(null, h, 'seeded CMT row should resolve via primeCache');
        System.assert(h instanceof RI_SubmissionCreateCallbackHandler);
    }

    @IsTest
    static void classNotImplementingInterfaceReturnsNull() {
        // The cast to RI_CallbackEventHandler fails — resolver catches and
        // returns null rather than propagating a ClassCastException.
        RI_CallbackEventHandlerResolver.overrideCache(
            new Map<String, RI_Callback_Event_Handler__mdt>{
                'WRONG.SHAPE' => row('WRONG.SHAPE', 'RI_CallbackEventHandlerResolver', true)
            }
        );
        System.assertEquals(null, RI_CallbackEventHandlerResolver.resolve('WRONG.SHAPE'));
    }
}

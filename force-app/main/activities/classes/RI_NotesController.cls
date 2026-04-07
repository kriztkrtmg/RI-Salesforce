/**
 * @description Controller for managing RI_Notes__c records (Notes Timeline)
 * @author      Binod Mishra
 * @date        2025-06-03
 * @group       Notes
 */
public with sharing class RI_NotesController {
    private static Map<String, NoteDataHandler> handlers = new Map<String, NoteDataHandler>{
        'Account' => new AccountNoteHandler(),
        'VRNA__Policy__c' => new PolicyNoteHandler(),
        'Product_Offering__c' => new ProductOfferingNoteHandler(),
        'Contact' => new ContactNoteHandler(),
        'Proposed_Carrier__c' => new ProposedCarrierNoteHandler(),
        'Task' => new TaskNoteHandler(),
        'Underwriting_Submission__c' => new UnderwritingSubmissionNoteHandler(),
        'Partner__c' => new PartnerNoteHandler()
    };

    /**
     * @description Get all notes related to a record (by Account, Policy, Contact, Product Offering, Proposed Carrier, or Task)
     * @param recordId The Id of the parent record
     * @return List of RI_Notes__c records
     */
    @AuraEnabled(cacheable=false)
    public static List<RI_Notes__c> getNotes(Id recordId) {
        if (!Schema.sObjectType.RI_Notes__c.isAccessible()) {
            return new List<RI_Notes__c>();
        }
        return [
            SELECT Id, Name, CreatedDate, CreatedBy.Name, Content__c, Priority__c
            FROM RI_Notes__c
            WHERE
                Account__c = :recordId
                OR Policy__c = :recordId
                OR Contact__c = :recordId
                OR Product_Offering__c = :recordId
                OR Proposed_Carrier__c = :recordId
                OR Task__c = :recordId
                OR Underwriting_Submission__c = :recordId
                OR Partner__c = :recordId
            ORDER BY CreatedDate DESC
        ];
    }

    /**
     * @description Get the 5 most recent notes related to a record
     * @param recordId The Id of the parent record
     * @return List of up to 5 RI_Notes__c records
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_Notes__c> getRecentNotes(Id recordId) {
        if (!Schema.sObjectType.RI_Notes__c.isAccessible()) {
            return new List<RI_Notes__c>();
        }
        return [
            SELECT Id, Name, CreatedDate, CreatedBy.Name, Content__c, Priority__c
            FROM RI_Notes__c
            WHERE
                Account__c = :recordId
                OR Policy__c = :recordId
                OR Contact__c = :recordId
                OR Product_Offering__c = :recordId
                OR Proposed_Carrier__c = :recordId
                OR Task__c = :recordId
                OR Underwriting_Submission__c = :recordId
                OR Partner__c = :recordId
            ORDER BY CreatedDate DESC
            LIMIT 5
        ];
    }

    /**
     * @description Get the highlighted notes related to a record
     * @param recordId The Id of the parent record
     * @return List of RI_Notes__c records
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_Notes__c> getHighlightedNotes(Id recordId) {
        if (!Schema.sObjectType.RI_Notes__c.isAccessible()) {
            return new List<RI_Notes__c>();
        }
        return [
            SELECT Id, Name, CreatedDate, CreatedBy.Name, Content__c, Priority__c
            FROM RI_Notes__c
            WHERE
                Show_In_Highlight__c = TRUE
                AND (Account__c = :recordId
                OR Policy__c = :recordId
                OR Contact__c = :recordId
                OR Product_Offering__c = :recordId
                OR Proposed_Carrier__c = :recordId
                OR Task__c = :recordId
                OR Partner__c = :recordId)
            ORDER BY CreatedDate DESC
        ];
    }

    /**
     * @description Save a new note record and return the recent notes
     * @param params Map with keys: parentId (Id), title (String), content (String), priority (String)
     * @return List of recent RI_Notes__c records after insert
     */
    @AuraEnabled
    public static RI_Notes__c saveNoteRecord(Map<String, Object> params) {
        try {
            return saveNoteRecordInternal(params);
        } catch (RI_ServiceException e) {
            AuraHandledException ahe = new AuraHandledException(e.getMessage());
            ahe.setMessage(e.getMessage());
            throw ahe;
        }
    }

    /**
     * @description REST-safe internal method for saving a note record
     */
    public static RI_Notes__c saveNoteRecordInternal(Map<String, Object> params) {
        if (!validateNoteData(params)) {
            return null;
        }

        Id parentId = (Id) params.get('parentId');
        String title = (String) params.get('title');
        String content = (String) params.get('content');
        String priority = params.containsKey('priority') ? (String) params.get('priority') : null;
        Boolean isHighlight = params.containsKey('isHighlight') ? (Boolean) params.get('isHighlight') : false;
        Boolean shareWithAgent = params.containsKey('shareWithAgent') ? (Boolean) params.get('shareWithAgent') : false;

        RI_Notes__c note = new RI_Notes__c();
        note.Name = title;
        note.Content__c = content;
        note.Priority__c = priority;
        note.Show_In_Highlight__c = isHighlight;
        note.Share_with_Agent__c = shareWithAgent;

        // Validate and populate the note, then restore the sharing setting
        validateNoteData(note, parentId);

        // The validateNoteData method overwrites the note object, so we need to restore our values
        note.Name = title;
        note.Content__c = content;
        note.Priority__c = priority;
        note.Show_In_Highlight__c = isHighlight;
        note.Share_with_Agent__c = shareWithAgent;

        return note;
    }

    /**
     * @description Validate the note data
     * @param params Map with keys: parentId (Id), title (String), content (String), priority (String)
     * @return Boolean indicating if the note data is valid
     */
    private static Boolean validateNoteData(Map<String, Object> params) {
        if (
            !Schema.sObjectType.RI_Notes__c.isCreateable() ||
            !Schema.sObjectType.RI_Notes__c.isAccessible() ||
            params.containsKey('parentId') == false ||
            params.containsKey('title') == false ||
            params.containsKey('content') == false
        ) {
            return false;
        }
        return true;
    }

    /**
     * @description Validate the note data
     * @param note The RI_Notes__c record to populate
     * @param parentId The Id of the parent record
     */
    private static void validateNoteData(RI_Notes__c note, Id parentId) {
        /**
         * @description Get the note data for the object type of the parent record
         * @param parentId The Id of the parent record
         * @return Map of field names and values to populate the note record
         */
        Map<String, Object> noteData = getNoteMap(parentId);
        if (noteData == null) {
            return;
        }

        populateNoteFields(note, noteData);

        try {
            insert note;
        } catch (Exception e) {
            throw new RI_ServiceException(e.getMessage());
        }
    }

    /**
     * @description Get the note data for the object type of the parent record
     * @param parentId The Id of the parent record
     * @return Map of field names and values to populate the note record
     */
    private static Map<String, Object> getNoteMap(Id parentId) {
        String objectType = parentId.getSObjectType().getDescribe().getName();

        if (objectType == null) {
            return null;
        }

        // Add a default handler for unknown object types
        if (!handlers.containsKey(objectType)) {
            return new Map<String, Object>{
                'Account__c' => parentId // Default to Account relationship
            };
        }

        Map<String, Object> noteData = getNoteDataForObjectType(objectType, parentId);

        if (noteData == null) {
            return null;
        }
        return noteData;
    }

    /**
     * @description Get the note data for the object type of the parent record
     * @param objectType The type of the parent record
     * @param parentId The Id of the parent record
     * @return Map of field names and values to populate the note record
     */
    private static Map<String, Object> getNoteDataForObjectType(String objectType, Id parentId) {
        NoteDataHandler handler = handlers.get(objectType);

        if (handler != null) {
            try {
                Map<String, Object> result = handler.getNoteData(parentId);
                return result;
            } catch (Exception e) {
                // Return default mapping if handler fails
                return new Map<String, Object>{ 'Account__c' => parentId };
            }
        }
        return null;
    }

    /**
     * @description Interface for note data handlers
     */
    private interface NoteDataHandler {
        /**
         * @description Get the note data for the object type of the parent record
         * @param parentId The Id of the parent record
         * @return Map of field names and values to populate the note record
         */
        Map<String, Object> getNoteData(Id parentId);
    }

    /**
     * @description Handler for Account object type
     */
    private with sharing class AccountNoteHandler implements NoteDataHandler {
        /**
         * @description Get the note data for the Account object type
         * @param parentId The Id of the parent record
         * @return Map of field names and values to populate the note record
         */
        public Map<String, Object> getNoteData(Id parentId) {
            return new Map<String, Object>{ 'Account__c' => parentId };
        }
    }

    /**
     * @description Handler for Policy object type
     */
    private with sharing class PolicyNoteHandler implements NoteDataHandler {
        /**
         * @description Get the note data for the Policy object type
         * @param parentId The Id of the parent record
         * @return Map of field names and values to populate the note record
         */
        public Map<String, Object> getNoteData(Id parentId) {
            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                return null;
            }
            VRNA__Policy__c policy = [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE Id = :parentId LIMIT 1];
            if (policy == null) {
                return null;
            }
            return new Map<String, Object>{ 'Policy__c' => policy.Id, 'Account__c' => policy.VRNA__Account__c };
        }
    }

    /**
     * @description Handler for Product Offering object type
     */
    private with sharing class ProductOfferingNoteHandler implements NoteDataHandler {
        /**
         * @description Get the note data for the Product Offering object type
         * @param parentId The Id of the parent record
         * @return Map of field names and values to populate the note record
         */
        public Map<String, Object> getNoteData(Id parentId) {
            if (!Schema.sObjectType.Product_Offering__c.isAccessible()) {
                return null;
            }
            Product_Offering__c product = [
                SELECT Id, Cross_Sell_Policy__c, Cross_Sell_Policy__r.VRNA__Account__c
                FROM Product_Offering__c
                WHERE Id = :parentId
                LIMIT 1
            ];
            if (product == null) {
                return null;
            }
            return new Map<String, Object>{
                'Product_Offering__c' => product.Id,
                'Policy__c' => product.Cross_Sell_Policy__c,
                'Account__c' => product.Cross_Sell_Policy__r.VRNA__Account__c
            };
        }
    }

    /**
     * @description Handler for Contact object type
     */
    private with sharing class ContactNoteHandler implements NoteDataHandler {
        /**
         * @description Get the note data for the Contact object type
         * @param parentId The Id of the parent record
         * @return Map of field names and values to populate the note record
         */
        public Map<String, Object> getNoteData(Id parentId) {
            if (!Schema.sObjectType.Contact.isAccessible()) {
                return null;
            }
            Contact contact = [SELECT Id, AccountId FROM Contact WHERE Id = :parentId LIMIT 1];
            if (contact == null) {
                return null;
            }
            return new Map<String, Object>{ 'Contact__c' => contact.Id, 'Account__c' => contact.AccountId };
        }
    }

    /**
     * @description Handler for Proposed Carrier object type
     */
    private with sharing class ProposedCarrierNoteHandler implements NoteDataHandler {
        /**
         * @description Get the note data for the Proposed Carrier object type
         * @param parentId The Id of the parent record
         * @return Map of field names and values to populate the note record
         */
        public Map<String, Object> getNoteData(Id parentId) {
            if (!Schema.sObjectType.Proposed_Carrier__c.isAccessible()) {
                return null;
            }
            Proposed_Carrier__c carrier = [
                SELECT Id, Policy__c, Policy__r.VRNA__Account__c
                FROM Proposed_Carrier__c
                WHERE Id = :parentId
                LIMIT 1
            ];
            if (carrier == null) {
                return null;
            }
            return new Map<String, Object>{
                'Proposed_Carrier__c' => carrier.Id,
                'Policy__c' => carrier.Policy__c,
                'Account__c' => carrier.Policy__r.VRNA__Account__c
            };
        }
    }

    /**
     * @description Handler for Task object type
     */
    private with sharing class TaskNoteHandler implements NoteDataHandler {
        /**
         * @description Get the note data for the Task object type
         * @param parentId The Id of the parent record
         * @return Map of field names and values to populate the note record
         */
        public Map<String, Object> getNoteData(Id parentId) {
            if (!Schema.sObjectType.Task.isAccessible()) {
                return null;
            }
            Task task = [SELECT Id, WhatId FROM Task WHERE Id = :parentId LIMIT 1];
            if (task == null) {
                return null;
            }
            if (task.WhatId != null) {
                Map<String, Object> noteData = getNoteMap(task.WhatId);
                if (noteData == null) {
                    return null;
                }
                noteData.put('Task__c', task.Id);
                return noteData;
            }
            return new Map<String, Object>{ 'Task__c' => task.Id };
        }
    }

    /**
     * @description Handler for Underwriting Submission object type
     */
    private with sharing class UnderwritingSubmissionNoteHandler implements NoteDataHandler {
        /**
         * @description Get the note data for the Underwriting Submission object type
         * @param parentId The Id of the parent record
         * @return Map of field names and values to populate the note record
         */
        public Map<String, Object> getNoteData(Id parentId) {
            if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
                return null;
            }

            Underwriting_Submission__c submission = [
                SELECT Id, Policy__c, Policy__r.VRNA__Account__c
                FROM Underwriting_Submission__c
                WHERE Id = :parentId
                LIMIT 1
            ];

            if (submission == null) {
                return new Map<String, Object>{ 'Underwriting_Submission__c' => parentId };
            }

            Map<String, Object> noteData = new Map<String, Object>{ 'Underwriting_Submission__c' => parentId };

            // Add Policy relationship if available
            if (submission.Policy__c != null) {
                noteData.put('Policy__c', submission.Policy__c);
            }

            // Add Account relationship if available (CRITICAL for document retrieval)
            if (submission.Policy__r != null && submission.Policy__r.VRNA__Account__c != null) {
                noteData.put('Account__c', submission.Policy__r.VRNA__Account__c);
            }

            return noteData;
        }
    }

    /**
     * @description Handler for Partner object type
     */
    private with sharing class PartnerNoteHandler implements NoteDataHandler {
        /**
         * @description Get the note data for the Partner object type
         * @param parentId The Id of the parent record
         * @return Map of field names and values to populate the note record
         */
        public Map<String, Object> getNoteData(Id parentId) {
            return new Map<String, Object>{ 'Partner__c' => parentId };
        }
    }

    /**
     * @description Populate the note fields with the note data
     * @param note The RI_Notes__c record to populate
     * @param noteData The Map of field names and values to populate the note record
     */
    private static void populateNoteFields(RI_Notes__c note, Map<String, Object> noteData) {
        for (String field : noteData.keySet()) {
            // Don't overwrite fields that are already set (like Share_with_Agent__c)
            if (note.get(field) == null || field == 'Share_with_Agent__c') {
                note.put(field, noteData.get(field));
            }
        }
    }

    /**
     * @description Get notes for a policy with sharing control
     * @param policyId The ID of the policy
     * @param isAgentView Whether this is an agent view (true) or UW view (false)
     * @return List of RI_Notes__c records filtered by sharing settings
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_Notes__c> getNotesForPolicy(Id policyId, Boolean isAgentView) {
        if (!Schema.sObjectType.RI_Notes__c.isAccessible()) {
            return new List<RI_Notes__c>();
        }

        if (isAgentView) {
            // Agents see notes that are explicitly shared, created directly on policy, or created by the agent
            Id currentUserId = UserInfo.getUserId();
            return [
                SELECT
                    Id,
                    Name,
                    Content__c,
                    CreatedDate,
                    CreatedBy.Name,
                    Priority__c,
                    Share_with_Agent__c,
                    Underwriting_Submission__c,
                    Policy__c
                FROM RI_Notes__c
                WHERE
                    Policy__c = :policyId
                    AND (Share_with_Agent__c = TRUE
                    OR Underwriting_Submission__c = NULL
                    OR CreatedById = :currentUserId)
                ORDER BY CreatedDate DESC
            ];
        } else {
            // UW team sees all notes related to the policy
            return [
                SELECT
                    Id,
                    Name,
                    Content__c,
                    CreatedDate,
                    CreatedBy.Name,
                    Priority__c,
                    Share_with_Agent__c,
                    Underwriting_Submission__c,
                    Policy__c
                FROM RI_Notes__c
                WHERE Policy__c = :policyId
                ORDER BY CreatedDate DESC
            ];
        }
    }

    /**
     * @description Get recent notes for a policy with sharing control
     * @param policyId The ID of the policy
     * @param isAgentView Whether this is an agent view (true) or UW view (false)
     * @param limitCount Maximum number of notes to return
     * @return List of recent RI_Notes__c records filtered by sharing settings
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_Notes__c> getRecentNotesForPolicy(Id policyId, Boolean isAgentView, Integer limitCount) {
        if (!Schema.sObjectType.RI_Notes__c.isAccessible()) {
            return new List<RI_Notes__c>();
        }

        if (isAgentView) {
            // Agents see notes that are explicitly shared, created directly on policy, or created by the agent
            Id currentUserId = UserInfo.getUserId();
            return [
                SELECT
                    Id,
                    Name,
                    Content__c,
                    CreatedDate,
                    CreatedBy.Name,
                    Priority__c,
                    Share_with_Agent__c,
                    Underwriting_Submission__c,
                    Policy__c
                FROM RI_Notes__c
                WHERE
                    Policy__c = :policyId
                    AND (Share_with_Agent__c = TRUE
                    OR Underwriting_Submission__c = NULL
                    OR CreatedById = :currentUserId)
                ORDER BY CreatedDate DESC
                LIMIT :limitCount
            ];
        } else {
            // UW team sees all notes related to the policy
            return [
                SELECT
                    Id,
                    Name,
                    Content__c,
                    CreatedDate,
                    CreatedBy.Name,
                    Priority__c,
                    Share_with_Agent__c,
                    Underwriting_Submission__c
                FROM RI_Notes__c
                WHERE Policy__c = :policyId
                ORDER BY CreatedDate DESC
                LIMIT :limitCount
            ];
        }
    }
}

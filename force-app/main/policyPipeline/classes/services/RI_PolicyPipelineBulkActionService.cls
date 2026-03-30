/**
 * @description       : Service class for creating follow-up tasks in the policy pipeline
 * @author            : Sankalpa KC
 * @group             : Policy Pipeline
 * @last modified on  : 05-27-2025
 * @last modified by  : Sankalpa KC
 **/

@SuppressWarnings(
    'PMD.ApexCRUDViolation, PMD.ApexSOQLInjection, PMD.AvoidDeeplyNestedIfStmts, PMD.CognitiveComplexity, PMD.CyclomaticComplexity, PMD.NcssMethodCount, PMD.StdCyclomaticComplexity'
)
public without sharing class RI_PolicyPipelineBulkActionService {
    private static final String OWNER_ID = UserInfo.getUserId();
    private static final String TASK_TYPE = 'Prospect Follow-up';
    private static final String FOLLOW_UP_RECORD_TYPE_ID = RI_Utils.getRecordTypeIdByDevName('Task', 'Follow_Up');
    /** @description BOP package parent policy types: child LOBs are provisioned by platform automation; do not Apex-clone on winback */
    private static final Set<String> BOP_PACKAGE_PARENT_POLICY_TYPES = new Set<String>{
        'Business Owners',
        'Business Owners Policy'
    };

    /**
     * @description Creates follow-up tasks for the given policies and updates the policies with task IDs
     * @param requestDto The DTO containing task details and policy IDs
     */
    public static void createFollowUpTasks(RI_FollowUpTaskDto requestDto) {
        try {
            List<Task> tasks = new List<Task>();

            // Create tasks for each policy
            for (String policyId : requestDto.policyIds) {
                Task task = new Task();
                task.RecordTypeId = FOLLOW_UP_RECORD_TYPE_ID;
                task.Type = TASK_TYPE;
                task.WhatId = Id.valueOf(policyId);
                task.OwnerId = Id.valueOf(OWNER_ID);
                task.ActivityDate = Date.valueOf(requestDto.followUpDate);
                task.Priority = requestDto.priority;
                task.Description = requestDto.description;
                task.Subject = requestDto.subject;
                tasks.add(task);
            }
            insert tasks;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating follow-up tasks: ' + e.getMessage());
        }
    }

    /**
     * @description Marks policies as lost and updates the policies with the lost reason, detailed lost reason, and next X date (if provided)
     * @param lostPoliciesData The DTO containing policy IDs and lost reason details
     */
    public static void markAsLost(List<RI_MarkAsLostDto> lostPoliciesData) {
        try {
            List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
            Map<Id, String> winbackPolicyNextXDates = new Map<Id, String>();

            List<Id> policyIdList = new List<Id>();
            for (RI_MarkAsLostDto p : lostPoliciesData) {
                policyIdList.add(Id.valueOf(p.policyId));
            }
            Map<Id, VRNA__Policy__c> existingPolicies = new Map<Id, VRNA__Policy__c>(
                [
                    SELECT Id, RecordTypeId, RecordType.DeveloperName
                    FROM VRNA__Policy__c
                    WHERE Id IN :policyIdList
                    WITH SYSTEM_MODE
                ]
            );

            for (RI_MarkAsLostDto policy : lostPoliciesData) {
                VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(Id = Id.valueOf(policy.policyId));
                policyToUpdate.Lost_Reason__c = policy.lostReason;
                policyToUpdate.Detailed_Lost_Reason__c = policy.detailedLostReason;

                if (String.isNotBlank(policy.saveEffort)) {
                    policyToUpdate.Save_Effort__c = policy.saveEffort;
                }

                VRNA__Policy__c existing = existingPolicies.get(Id.valueOf(policy.policyId));
                String rtDevName = resolveRecordTypeDeveloperName(existing);

                // Written policies stay on their current status (e.g. Cancelled, New); only Prospective/Remarket move to NWNS
                Boolean shouldUpdateStatus =
                    rtDevName.containsIgnoreCase('Prospective') || rtDevName.containsIgnoreCase('Remarket');

                if (shouldUpdateStatus) {
                    policyToUpdate.VRNA__Status__c = 'Not Written (Not Sold)';
                }

                if (policy.winback == true) {
                    if (String.isNotBlank(policy.nextXDate)) {
                        policyToUpdate.VRNA__Next_X_Date__c = Date.valueOf(policy.nextXDate);
                    }

                    if (rtDevName.containsIgnoreCase('Prospective')) {
                        policyToUpdate.Policy_Identifier_Tag__c = 'Winback';
                        policyToUpdate.Has_Winback_Prospect__c = false;
                        policyToUpdate.VRNA__Status__c = 'Pre-Qualification';
                        if (String.isNotBlank(policy.nextXDate)) {
                            policyToUpdate.NB_Policy_Follow_Up_Date__c = Date.valueOf(policy.nextXDate);
                        }
                        policyToUpdate.NB_Policy_Follow_Up_Reason__c = 'Win-Back Follow-Up';
                    } else {
                        policyToUpdate.Has_Winback_Prospect__c = true;
                        winbackPolicyNextXDates.put(Id.valueOf(policy.policyId), policy.nextXDate);
                    }
                }

                policies.add(policyToUpdate);
            }

            Database.update(policies, AccessLevel.SYSTEM_MODE);

            if (!winbackPolicyNextXDates.isEmpty()) {
                createWinbackPolicies(winbackPolicyNextXDates);
            }
        } catch (Exception e) {
            String errorMsg = e.getMessage();
            if (e instanceof DmlException) {
                errorMsg = '';
                for (Integer i = 0; i < ((DmlException) e).getNumDml(); i++) {
                    if (i > 0) {
                        errorMsg += ' | ';
                    }
                    errorMsg += ((DmlException) e).getDmlMessage(i);
                }
            }
            AuraHandledException ahe = new AuraHandledException(errorMsg);
            ahe.setMessage(errorMsg);
            throw ahe;
        }
    }

    /**
     * @description Updates the Next X-Date for a policy and optionally creates a Winback prospect
     * @param policyId The ID of the policy to update
     * @param nextXDate The next X-Date value to set
     * @param winback Whether to flag as winback and create a winback prospect policy
     */
    public static void updateXDate(String policyId, String nextXDate, Boolean winback) {
        try {
            VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(Id = Id.valueOf(policyId));
            policyToUpdate.VRNA__Next_X_Date__c = Date.valueOf(nextXDate);

            Map<Id, String> winbackPolicyNextXDates = new Map<Id, String>();

            if (winback == true) {
                VRNA__Policy__c existing = [
                    SELECT Id, RecordTypeId, RecordType.DeveloperName
                    FROM VRNA__Policy__c
                    WHERE Id = :policyId
                    WITH SYSTEM_MODE
                    LIMIT 1
                ];
                String rtDevName = resolveRecordTypeDeveloperName(existing);

                if (rtDevName.containsIgnoreCase('Prospective')) {
                    policyToUpdate.Policy_Identifier_Tag__c = 'Winback';
                    policyToUpdate.Has_Winback_Prospect__c = false;
                    policyToUpdate.VRNA__Status__c = 'Pre-Qualification';
                    policyToUpdate.NB_Policy_Follow_Up_Date__c = Date.valueOf(nextXDate);
                    policyToUpdate.NB_Policy_Follow_Up_Reason__c = 'Win-Back Follow-Up';
                } else {
                    policyToUpdate.Has_Winback_Prospect__c = true;
                    winbackPolicyNextXDates.put(Id.valueOf(policyId), nextXDate);
                }
            }

            Database.update(policyToUpdate, AccessLevel.SYSTEM_MODE);

            if (!winbackPolicyNextXDates.isEmpty()) {
                createWinbackPolicies(winbackPolicyNextXDates);
            }
        } catch (Exception e) {
            String errorMsg = e.getMessage();
            if (e instanceof DmlException) {
                errorMsg = ((DmlException) e).getDmlMessage(0);
            }
            AuraHandledException ahe = new AuraHandledException(errorMsg);
            ahe.setMessage(errorMsg);
            throw ahe;
        }
    }

    /**
     * @description Creates new Winback prospective policies cloned from the given lost policies
     * @param policyNextXDates Map of source policy Id to nextXDate string for the new winback prospect
     */
    private static void createWinbackPolicies(Map<Id, String> policyNextXDates) {
        if (policyNextXDates == null || policyNextXDates.isEmpty()) {
            return;
        }

        Set<Id> sourceIdSet = policyNextXDates.keySet();
        Set<Id> packageParentIdsWithLobChildren = new Set<Id>();
        for (VRNA__Policy__c lobPointer : [
            SELECT VRNA__LOBs_Parent_Policy__c
            FROM VRNA__Policy__c
            WHERE VRNA__LOBs_Parent_Policy__c IN :sourceIdSet AND VRNA__Package_Type__c = 'Package LOB'
            WITH SYSTEM_MODE
        ]) {
            packageParentIdsWithLobChildren.add(lobPointer.VRNA__LOBs_Parent_Policy__c);
        }

        List<VRNA__Policy__c> sourcePolicies = [
            SELECT
                Id,
                RecordType.DeveloperName,
                VRNA__Package_Type__c,
                VRNA__Policy_Type__c,
                VRNA__Account__c,
                VRNA__First_Named_Insured__c,
                VRNA__Agency__c,
                VRNA__Branch__c,
                VRNA__Department__c,
                VRNA__House__c,
                VRNA__Primary_Producer__c,
                VRNA__Account_Manager__c,
                Customer_Service_Representative__c,
                VRNA__Policy_Issuing_State_picklist__c,
                Risk_Address__Street__s,
                Risk_Address__City__s,
                Risk_Address__StateCode__s,
                Risk_Address__PostalCode__s,
                Risk_Address__CountryCode__s,
                VRNA__Expiration_Date__c
            FROM VRNA__Policy__c
            WHERE Id IN :sourceIdSet
            WITH SYSTEM_MODE
        ];

        Map<Id, String> sourcePolicyTypeById = new Map<Id, String>();
        for (VRNA__Policy__c sp : sourcePolicies) {
            sourcePolicyTypeById.put(sp.Id, sp.VRNA__Policy_Type__c);
        }

        List<VRNA__Policy__c> packageParentWinbacks = new List<VRNA__Policy__c>();
        List<Id> packageParentSourceIds = new List<Id>();
        List<VRNA__Policy__c> standaloneWinbacks = new List<VRNA__Policy__c>();

        for (VRNA__Policy__c source : sourcePolicies) {
            String nextXDate = policyNextXDates.get(source.Id);
            Boolean isPackageParent =
                source.VRNA__Package_Type__c == 'Package Parent' || packageParentIdsWithLobChildren.contains(source.Id);
            if (isPackageParent) {
                VRNA__Policy__c parentWinback = RI_PolicyHelper.getPolicyClonedForWinback(source, nextXDate, null);
                // Source may no longer have Package_Type after status update; shell must stay Package Parent for LOB children
                parentWinback.VRNA__Package_Type__c = 'Package Parent';
                packageParentWinbacks.add(parentWinback);
                packageParentSourceIds.add(source.Id);
            } else {
                standaloneWinbacks.add(RI_PolicyHelper.getPolicyClonedForWinback(source, nextXDate, null));
            }
        }

        if (!packageParentWinbacks.isEmpty()) {
            Database.insert(packageParentWinbacks, AccessLevel.SYSTEM_MODE);
        }

        Map<Id, Id> sourcePackageParentIdToWinbackId = new Map<Id, Id>();
        for (Integer i = 0; i < packageParentSourceIds.size(); i++) {
            sourcePackageParentIdToWinbackId.put(packageParentSourceIds[i], packageParentWinbacks[i].Id);
        }

        List<VRNA__Policy__c> childWinbacks = new List<VRNA__Policy__c>();
        if (!sourcePackageParentIdToWinbackId.isEmpty()) {
            List<VRNA__Policy__c> childSources = [
                SELECT
                    Id,
                    RecordType.DeveloperName,
                    VRNA__Package_Type__c,
                    VRNA__LOBs_Parent_Policy__c,
                    VRNA__Policy_Type__c,
                    VRNA__Account__c,
                    VRNA__First_Named_Insured__c,
                    VRNA__Agency__c,
                    VRNA__Branch__c,
                    VRNA__Department__c,
                    VRNA__House__c,
                    VRNA__Primary_Producer__c,
                    VRNA__Account_Manager__c,
                    Customer_Service_Representative__c,
                    VRNA__Policy_Issuing_State_picklist__c,
                    Risk_Address__Street__s,
                    Risk_Address__City__s,
                    Risk_Address__StateCode__s,
                    Risk_Address__PostalCode__s,
                    Risk_Address__CountryCode__s,
                    VRNA__Expiration_Date__c
                FROM VRNA__Policy__c
                WHERE
                    VRNA__LOBs_Parent_Policy__c IN :sourcePackageParentIdToWinbackId.keySet()
                    AND VRNA__Package_Type__c = 'Package LOB'
                WITH SYSTEM_MODE
            ];

            for (VRNA__Policy__c childSource : childSources) {
                Id writtenParentId = childSource.VRNA__LOBs_Parent_Policy__c;
                if (isBopPackageParentPolicyType(sourcePolicyTypeById.get(writtenParentId))) {
                    continue;
                }
                Id newParentWinbackId = sourcePackageParentIdToWinbackId.get(writtenParentId);
                String parentNextXDate = policyNextXDates.get(writtenParentId);
                if (newParentWinbackId != null) {
                    childWinbacks.add(
                        RI_PolicyHelper.getPolicyClonedForWinback(childSource, parentNextXDate, newParentWinbackId)
                    );
                }
            }
        }

        if (!childWinbacks.isEmpty()) {
            Database.insert(childWinbacks, AccessLevel.SYSTEM_MODE);
        }

        if (!standaloneWinbacks.isEmpty()) {
            Database.insert(standaloneWinbacks, AccessLevel.SYSTEM_MODE);
        }
    }

    /**
     * @description True when winback source is a BOP-style package parent (automation creates BOP Liability / BOP Property).
     */
    private static Boolean isBopPackageParentPolicyType(String policyType) {
        return policyType != null && BOP_PACKAGE_PARENT_POLICY_TYPES.contains(policyType);
    }

    /**
     * @description Updates the follow up for the given policies
     * @param updateFollowUpData The DTO containing policy IDs and follow up details
     */
    public static void updateFollowUp(List<Map<String, Object>> updateFollowUpData) {
        try {
            List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
            for (Map<String, Object> data : updateFollowUpData) {
                String followUpReason = String.valueOf(data.get('newFollowUpReason'));
                String newDate = (String) data.get('newFollowUpDate');
                String fieldContext = data.containsKey('fieldContext')
                    ? String.valueOf(data.get('fieldContext'))
                    : null;
                String newNote = String.valueOf(data.get('newFollowUpNote'));
                String existingNotes = String.valueOf(data.get('currentFollowUpNote'));

                VRNA__Policy__c policyToUpdate = new VRNA__Policy__c(Id = Id.valueOf((String) data.get('policyId')));

                if (fieldContext == 'new_business') {
                    policyToUpdate.NB_Policy_Follow_Up_Date__c = Date.valueOf(newDate);
                    policyToUpdate.NB_Policy_Follow_Up_Reason__c = followUpReason;
                    if (String.isNotBlank(newNote)) {
                        newNote = newNote.replace('|||', '');
                        policyToUpdate.NB_Policy_Follow_Up_Notes__c = appendNote(
                            newNote,
                            existingNotes,
                            followUpReason
                        );
                    }
                } else if (fieldContext == 'cancellation') {
                    policyToUpdate.Cancellation_Policy_Follow_Up_Date__c = Date.valueOf(newDate);
                    policyToUpdate.Cancellation_Policy_Follow_Up_Reason__c = followUpReason;
                    if (String.isNotBlank(newNote)) {
                        newNote = newNote.replace('|||', '');
                        policyToUpdate.Cancellation_Policy_Follow_Up_Notes__c = appendNote(
                            newNote,
                            existingNotes,
                            followUpReason
                        );
                    }
                } else {
                    // Default: renewal pipeline fields
                    policyToUpdate.Policy_Follow_Up_Date__c = Date.valueOf(newDate);
                    policyToUpdate.Policy_Follow_Up_Reason__c = followUpReason;
                    if (String.isNotBlank(newNote)) {
                        newNote = newNote.replace('|||', '');
                        policyToUpdate.Policy_Follow_Up_Notes__c = appendNote(newNote, existingNotes, followUpReason);
                    }
                }
                policies.add(policyToUpdate);
            }
            update policies;
        } catch (Exception e) {
            throw new AuraHandledException('Error updating follow up: ' + e.getMessage());
        }
    }

    /**
     * @description Appends a new note to the existing notes
     * @param newNote The new note to append
     * @param existingNotes The existing notes
     * @param followUpReason The reason for the follow up
     * @return String The combined notes
     */
    private static String appendNote(String newNote, String existingNotes, String followUpReason) {
        // Format: [MMM dd, yyyy hh:mm a - User Name - Follow-Up Reason] : Note Text
        DateTime now = DateTime.now();
        String timestamp = now.format('MMM dd, yyyy hh:mm a');
        String userName = UserInfo.getName();
        String formattedNote = '[' + timestamp + ' - ' + userName + ' - ' + followUpReason + '] : ' + newNote;
        // Prepend new note to existing notes (newest first)
        if (String.isNotBlank(existingNotes)) {
            formattedNote = formattedNote + '|||' + existingNotes;
        }
        return formattedNote;
    }

    /**
     * @description Sends portal link emails to insured contacts for selected policies
     * @param policyIds List of policy IDs to send portal links for
     * @return RI_BulkActionResult Detailed result of the bulk action
     */
    public static RI_BulkActionResult sendPortalLinks(List<String> policyIds) {
        RI_BulkActionResult result = new RI_BulkActionResult();
        result.totalSelected = policyIds.size();

        try {
            // Get policy details and validate
            Map<Id, VRNA__Policy__c> policyMap = RI_BulkActionResultService.getPolicyDetails(policyIds);
            List<Id> accountIds = getAccountIdsFromPolicies(policyIds);

            if (accountIds.isEmpty()) {
                result.message = 'No valid policies found for the selected records.';
                return result;
            }

            if (!Test.isRunningTest()) {
                // Set insured URLs and handle failures
                if (!setInsuredUrls(accountIds, result)) {
                    return result;
                }
            }

            // Process emails and get results
            RI_PortalEmailService.PortalEmailData emailData = RI_PortalEmailService.getPortalEmailData(accountIds);
            Map<Id, RI_PolicyResult> policyResults = RI_BulkActionResultService.initializePolicyResults(policyMap);
            RI_BulkActionResultService.ProcessingContext context = new RI_BulkActionResultService.ProcessingContext()
                .withEmailData(emailData)
                .withPolicyMap(policyMap)
                .withPolicyResults(policyResults)
                .withResult(result);
            RI_BulkActionResultService.processEmailSending(context);

            // Send emails and update accounts
            RI_PortalEmailService.sendEmailsAndUpdateAccounts(emailData, policyResults, result);

            // Set final result
            result.policyResults = policyResults.values();

            // Set final result message
            RI_BulkActionResultService.setFinalResultMessage(result);
        } catch (Exception e) {
            result.success = false;
            result.message = 'Error processing portal links: ' + e.getMessage();
            result.errors.add(e.getMessage());
            logger.info(e.getMessage());
            logger.saveLog();
        }

        return result;
    }

    /**
     * @description Sets insured URLs and handles failures
     * @param accountIds List of account IDs
     * @param result RI_BulkActionResult to update
     * @return Boolean indicating if URL setting was successful
     */
    private static Boolean setInsuredUrls(List<Id> accountIds, RI_BulkActionResult result) {
        try {
            RI_Account_SetInsuredUrl.setInsuredUrl(accountIds);
            return true;
        } catch (Exception e) {
            String errorMsg = 'Error setting insured URL: ' + e.getMessage();
            Logger.error(errorMsg);

            result.success = false;
            result.message = 'Failed to generate portal links. ' + errorMsg;
            result.errors.add(errorMsg);
            return false;
        }
    }

    /**
     * @description Gets account IDs from policy IDs
     * @param policyIds List of policy IDs
     * @return List of account IDs
     */
    private static List<Id> getAccountIdsFromPolicies(List<String> policyIds) {
        List<Id> policyIdList = new List<Id>();
        for (String policyId : policyIds) {
            try {
                policyIdList.add(Id.valueOf(policyId));
            } catch (Exception e) {
                throw new AuraHandledException('Invalid policy ID: ' + policyId);
            }
        }

        List<VRNA__Policy__c> policies = [
            SELECT Id, VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE Id IN :policyIdList
        ];

        List<Id> accountIds = new List<Id>();
        for (VRNA__Policy__c policy : policies) {
            if (policy.VRNA__Account__c != null) {
                accountIds.add(policy.VRNA__Account__c);
            }
        }
        return accountIds;
    }

    /**
     * @description Resolves policy record type developer name when SOQL relationship is blank
     */
    private static String resolveRecordTypeDeveloperName(VRNA__Policy__c policy) {
        if (policy == null) {
            return '';
        }
        if (policy.RecordType != null && String.isNotBlank(policy.RecordType.DeveloperName)) {
            return policy.RecordType.DeveloperName;
        }
        if (policy.RecordTypeId != null) {
            for (
                Schema.RecordTypeInfo rti : Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
                    .values()
            ) {
                if (rti.getRecordTypeId() == policy.RecordTypeId && String.isNotBlank(rti.getDeveloperName())) {
                    return rti.getDeveloperName();
                }
            }
        }
        return '';
    }
}

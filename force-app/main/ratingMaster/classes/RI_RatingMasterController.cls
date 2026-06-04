/**
 * Thin controller for Rating Master LWC.
 * All business logic is in RI_RatingMasterService / RI_RatingMasterQuestionService.
 * Question-related methods return RI_RMQuestionWrapper (cloned infra).
 */
public with sharing class RI_RatingMasterController {
    @AuraEnabled(cacheable=true)
    public static List<RI_RatingMasterDTO.PolicyWrapper> getPolicyDetails(List<String> policyIds) {
        try {
            return RI_RatingMasterService.getPolicies(policyIds);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Returns the latest in-progress QR status per policy. The LWC uses this to pick the
     * first policy still mid-Q&A on resume, instead of the last one with any QR data.
     */
    @AuraEnabled
    public static Map<Id, String> getPolicyQuoteRequestStatuses(List<String> policyIds) {
        try {
            return RI_RatingMasterSelector.queryPolicyQuoteRequestStatuses(policyIds);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Marks a Quote Request as 'Ready to Submit'. Called when the user clears the last
     * dynamic header of a policy so the next-policy/resume logic can distinguish "done
     * with Q&A" from "still answering".
     */
    @AuraEnabled
    public static void markQuoteRequestReadyToSubmit(String quoteRequestId) {
        try {
            RI_RatingMasterQuestionService.markQuoteRequestReadyToSubmit(quoteRequestId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static RI_RatingMasterDTO.QuotingSessionState getQuotingSession(String policyId) {
        try {
            return RI_RatingMasterService.getQuotingSession(policyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static RI_RatingMasterDTO.CarrierDataWrapper getCarrierData(String policyId) {
        try {
            return RI_RatingMasterService.getCarrierDataForPolicy(policyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Returns true when at least one of the supplied policies has rater carriers available
     * (Rater_Available__c=TRUE rows in its state/LOB/department scope). The Flow LWC uses
     * this to skip the address-verification modal for policy sets that can only be browsed
     * as a market list — no quoting means no address needed.
     */
    @AuraEnabled(cacheable=true)
    public static Boolean hasAnyRaterCarrierForPolicies(List<String> policyIds) {
        try {
            if (policyIds == null || policyIds.isEmpty()) {
                return false;
            }
            for (VRNA__Policy__c p : RI_RatingMasterSelector.queryPolicies(policyIds)) {
                if (policyHasRaterCarrier(p)) {
                    return true;
                }
            }
            return false;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Per-policy version of {@link #hasAnyRaterCarrierForPolicies}: TRUE when this single
     * policy has rater carriers available — the same condition that surfaces the rater table
     * on the "Select Carriers" step. ri_ratingMasterQuotesView uses it to hide the Re-Quote
     * action on Quotes cards whose policy can only be browsed as a market list: no rater
     * carriers means there is nothing to re-rate. Works uniformly across Home/Auto/Flood/etc.
     */
    @AuraEnabled(cacheable=true)
    public static Boolean hasRaterCarrierForPolicy(String policyId) {
        try {
            if (String.isBlank(policyId)) {
                return false;
            }
            VRNA__Policy__c p = RI_RatingMasterSelector.queryPolicy(policyId);
            return p != null && policyHasRaterCarrier(p);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Shared rater-availability test for a single policy record. Flood policies frequently
     * have a blank issuing-state picklist; fall back to the risk-address state so this gate
     * doesn't wrongly report "nothing quotable" — which (for the address-verification modal)
     * would leave the quote payload with an empty address that Phoenix rejects (same root
     * cause as VRNA-12416).
     */
    private static Boolean policyHasRaterCarrier(VRNA__Policy__c p) {
        String state = String.isNotBlank(p.VRNA__Policy_Issuing_State_picklist__c)
            ? p.VRNA__Policy_Issuing_State_picklist__c
            : p.Risk_Address__StateCode__s;
        return RI_RatingMasterSelector.hasAnyRaterCarrier(
            state,
            p.VRNA__Policy_Type__c,
            p.VRNA__Department__c
        );
    }

    @AuraEnabled
    public static RI_RatingMasterDTO.StartQuotingResult startQuoting(
        String policyId,
        List<String> carrierCodes,
        Boolean isFullQuote,
        Map<String, String> addressData,
        List<String> floodCarrierCodes
    ) {
        try {
            return RI_RatingMasterService.startQuoting(
                policyId,
                carrierCodes,
                isFullQuote,
                addressData,
                floodCarrierCodes
            );
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Fetches questions for a specific category header from Phoenix API.
     * Returns RI_RMQuestionWrapper with full field set (typeahead, journey, form, validation).
     */
    @AuraEnabled
    public static List<RI_RMQuestionWrapper> getQuestionsForCategory(String quoteRequestId, String category) {
        try {
            return RI_RatingMasterQuestionService.getQuestionsForCategory(quoteRequestId, category);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Saves answered questions to the Quote_Request__c JSON payload.
     * Separated from question fetch to avoid DML + callout in same transaction.
     */
    @AuraEnabled
    public static void saveAnswers(String quoteRequestId, String answeredQuestionsJson, String currentHeaderApiName) {
        try {
            List<RI_RMQuestionWrapper> answeredQuestions = (List<RI_RMQuestionWrapper>) JSON.deserialize(
                answeredQuestionsJson,
                List<RI_RMQuestionWrapper>.class
            );
            RI_RatingMasterQuestionService.saveAnswers(quoteRequestId, answeredQuestions, currentHeaderApiName);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<RI_RatingMasterDTO.QuestionHeaderWrapper> updateQuoteRequestCarriers(
        String quoteRequestId,
        List<String> carrierCodes,
        Boolean isFullQuote,
        List<String> floodCarrierCodes
    ) {
        try {
            return RI_RatingMasterService.updateQuoteRequestCarriers(
                quoteRequestId,
                carrierCodes,
                isFullQuote,
                floodCarrierCodes
            );
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Fetches follow-up questions. Receives the triggering question(s) as JSON.
     * Uses RI_RMPayloadGenerator internally to deep-merge with stored payload.
     * @param selectedAssetId Optional Vehicle__c / Driver__c ID when the user picked
     *        a chip on the parent form entry. Lets follow-ups inherit the same asset's
     *        data (e.g. Vehicle VIN → VIN-specific follow-ups).
     */
    @AuraEnabled
    public static List<RI_RMQuestionWrapper> getFollowUpQuestions(
        String quoteRequestId,
        String category,
        String triggeringQuestionsJson,
        String selectedAssetId
    ) {
        try {
            List<RI_RMQuestionWrapper> triggeringQuestions = (List<RI_RMQuestionWrapper>) JSON.deserialize(
                triggeringQuestionsJson,
                List<RI_RMQuestionWrapper>.class
            );
            return RI_RatingMasterQuestionService.getFollowUpQuestions(
                quoteRequestId,
                category,
                triggeringQuestions,
                selectedAssetId
            );
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static RI_RatingMasterDTO.PolicyConfirmationData getPolicyConfirmationData(String policyId) {
        try {
            return RI_RatingMasterService.getPolicyConfirmationData(policyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void saveEffectiveDate(String policyId, Date effectiveDate) {
        try {
            VRNA__Policy__c p = new VRNA__Policy__c(Id = policyId, VRNA__Effective_Date__c = effectiveDate);
            update p;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static List<RI_RatingMasterDTO.MultiPolicyConfirmation> getMultiPolicyConfirmationData(
        List<String> policyIds,
        Boolean allowFlood
    ) {
        try {
            return RI_RatingMasterService.getMultiPolicyConfirmationData(policyIds, allowFlood == true);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void saveEffectiveDates(Map<String, String> effectiveDateByPolicyId) {
        try {
            RI_RatingMasterService.saveEffectiveDates(effectiveDateByPolicyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Persists Risk Address edits made from the multi-confirm modal back to each
     * policy, and migrates any paired Flood policy's Risk Address to match.
     * Safe to pass every policy's confirmed address — unchanged entries are a no-op.
     */
    @AuraEnabled
    public static void saveRiskAddresses(Map<String, Map<String, String>> addressByPolicyId) {
        try {
            RI_RatingMasterService.saveRiskAddresses(addressByPolicyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Confirm-time Flood bundle prep. Called from the multi-policy confirmation modal after
     * the user confirms effective dates + addresses. For each Homeowners policy in the input,
     * finds-or-creates the paired Flood policy + Flood Quote_Request__c using the user's
     * confirmed address. Returns the pairings so the LWC can hand `floodQuoteRequestId`
     * straight to `submitQuote` later and skip the find-or-create DML on the hot path.
     */
    @AuraEnabled
    public static List<RI_RatingMasterDTO.PreparedFloodBundle> prepareFloodBundlesForPolicies(
        Map<String, Map<String, String>> addressByPolicyId
    ) {
        try {
            return RI_RatingMasterService.prepareFloodBundlesForPolicies(addressByPolicyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // ── New Methods for Typeahead, Journey, Address ──

    /**
     * Gets choices for a dependent/journey question based on parent answers.
     */
    @AuraEnabled
    public static List<RI_RMChoiceWrapper> getChoicesForDependentQuestion(
        Id quoteRequestId,
        String questionToGetChoicesFor,
        List<RI_RMQuestionWrapper> answeredQuestions
    ) {
        try {
            Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
            return RI_RMChoiceCalloutService.getChoicesForQuestion(qr, questionToGetChoicesFor, answeredQuestions);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Gets typeahead choices based on user-typed text.
     */
    @AuraEnabled
    public static List<RI_RMChoiceWrapper> getChoicesForTypeahead(
        Id quoteRequestId,
        String questionId,
        String valueTyped,
        Boolean useCode
    ) {
        try {
            Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
            if (useCode) {
                return RI_RMChoiceCalloutService.getChoiceForTypeaheadCode(qr, questionId, valueTyped);
            }
            return RI_RMChoiceCalloutService.getChoicesForTypeahead(qr, questionId, valueTyped);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Gets address details from Google Places API.
     */
    @AuraEnabled
    public static Map<String, String> getPlaceDetails(String placeId) {
        try {
            RI_GoogleApiResponseClasses.GoogleDetailsResponse placeDetails = RI_GoogleApis.getDetailsForPlace(placeId);
            return RI_AddressHelpers.buildGoogleAddressPayload(placeDetails);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // ── Prism Quote Submission + Results ──

    /**
     * Builds final payload and submits quote to Prism.
     * Returns the transaction ID for polling.
     *
     * Side-effect for Homeowners policies: also auto-bundles a Flood submission using the
     * same Home payload with the carrier list swapped for Phoenix's Flood carriers. The
     * Flood quote is invisible to the user in the sidebar — it surfaces only in the
     * separate Flood section of the Quotes view.
     *
     * Flood branch selection:
     *   - `floodQuoteRequestId` supplied: fast path — load the Flood QR, build+submit its
     *     payload, no find-or-create DML.
     *   - blank: fallback (resume after page refresh) via `ensureFloodBundleForHome`.
     *
     * Failures on the Flood side are logged but never bubble up, so the Home return value
     * is never blocked.
     */
    @AuraEnabled
    public static String submitQuote(String quoteRequestId, String floodQuoteRequestId) {
        try {
            Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);

            // Preserve _formEntryData from existing payload before rebuild
            Map<String, Object> oldPayload = String.isNotBlank(qr.JSON_Payload__c)
                ? (Map<String, Object>) JSON.deserializeUntyped(qr.JSON_Payload__c)
                : new Map<String, Object>();

            // Flood is optional with Home: only rate Flood when the user actually selected
            // Flood carriers. Read the stashed selection from the current payload BEFORE the
            // rebuild below strips _floodCarrierCodes. Empty → Home-only submission.
            List<String> selectedFloodCodes = RI_RatingMasterService.readFloodCarrierCodes(qr.JSON_Payload__c);
            Boolean hasFloodSelection = selectedFloodCodes != null && !selectedFloodCodes.isEmpty();

            // Build final submission payload with statusOfTransaction node
            String submissionPayload = new RI_RMPayloadGenerator()
                .setQuestions(new List<RI_RMQuestionWrapper>())
                .setQuoteRequest(qr)
                .setUseExistingPolicyData(true)
                .setBuildForQuoteSubmission(true)
                .build();

            // Carry over stashed keys the payload rebuild drops, so they survive submission:
            //  - _formEntryData: form entries
            //  - _floodCarrierCodes: the user's Flood selection. Without this it's lost on
            //    submit, so resume shows Flood unchecked and a re-submit can't re-rate it.
            Boolean carryFormEntry = oldPayload.containsKey('_formEntryData');
            Boolean carryFloodCodes = oldPayload.containsKey('_floodCarrierCodes');
            if (carryFormEntry || carryFloodCodes) {
                Map<String, Object> newPayload = (Map<String, Object>) JSON.deserializeUntyped(submissionPayload);
                if (carryFormEntry) {
                    newPayload.put('_formEntryData', oldPayload.get('_formEntryData'));
                }
                if (carryFloodCodes) {
                    newPayload.put('_floodCarrierCodes', oldPayload.get('_floodCarrierCodes'));
                }
                submissionPayload = JSON.serialize(newPayload);
            }

            qr.JSON_Payload__c = submissionPayload;

            // Flood bundle resolution — only when the user selected Flood carriers (Flood is
            // optional with Home). No selection → floodBundle stays null → Home-only, no Flood rate.
            //  - Fast path: a pre-computed Flood QR ID was prepared at confirm time.
            //  - Fallback: find-or-create on the fly (e.g. resume after page refresh).
            RI_RatingMasterDTO.FloodBundle floodBundle = null;
            if (hasFloodSelection) {
                try {
                    if (String.isNotBlank(floodQuoteRequestId)) {
                        String stateHint = qr.Policy__r != null
                            ? qr.Policy__r.VRNA__Policy_Issuing_State_picklist__c
                            : null;
                        floodBundle = RI_RatingMasterService.buildFloodSubmissionForQR(
                            floodQuoteRequestId,
                            submissionPayload,
                            stateHint,
                            qr.Quick_Quote__c
                        );
                    } else {
                        floodBundle = RI_RatingMasterService.ensureFloodBundleForHome(qr, submissionPayload);
                    }
                } catch (Exception floodSetupEx) {
                }
            }

            // Submit to Prism for Home
            String transactionId = RI_RMPrismService.submitQuote(qr);

            // Submit to Prism for Flood (same endpoint, LOB='flood'). Wrapped so a Flood
            // failure never blocks the Home return value.
            String floodTransactionId = null;
            if (floodBundle != null && floodBundle.floodQr != null) {
                try {
                    floodTransactionId = RI_RMPrismService.submitQuote(floodBundle.floodQr);
                } catch (Exception floodSubmitEx) {
                }
            }

            // Persist via @Future (avoids "uncommitted work pending" callout error)
            RI_RMQuoteResultHelper.updateQuoteRequestAfterSubmit(qr.Id, submissionPayload, transactionId);
            if (floodBundle != null && floodBundle.floodQuoteRequestId != null) {
                RI_RMQuoteResultHelper.updateFloodQuoteRequestAfterSubmit(
                    floodBundle.floodQuoteRequestId,
                    floodBundle.floodPayload,
                    floodTransactionId,
                    floodBundle.carrierCodes,
                    floodBundle.quickQuote
                );
            }

            // Check effective date. If the helper bumped the Home's date forward
            // to today, propagate that to the paired Flood so the two stay aligned.
            RI_PolicyHelper.checkIfEffectiveDateIsPastThenUpdateToNow(qr.Policy__c);
            RI_RatingMasterService.syncFloodEffectiveDateFromHome(qr.Policy__c);

            return transactionId;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Returns Flood card data for the Quotes view's separate Flood section.
     * For each Home policy in the input, returns the paired Flood Quote_Request__c
     * (matched by account + Risk Address). One Flood card per matching Home.
     */
    @AuraEnabled
    public static List<RI_RatingMasterDTO.FloodCardWrapper> getFloodCardsForPolicies(List<String> policyIds) {
        try {
            List<Id> ids = new List<Id>();
            if (policyIds != null) {
                for (String pid : policyIds) {
                    if (String.isNotBlank(pid)) {
                        ids.add(pid);
                    }
                }
            }
            return RI_RatingMasterService.getFloodCardsForPolicies(ids);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Polls Prism for quote status per carrier (lightweight check).
     */
    @AuraEnabled
    public static List<RI_RMPrismService.QuoteStatusResponse> checkQuoteStatus(String quoteRequestId) {
        try {
            Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
            // Transaction ID may not be persisted yet (@Future), return empty to retry
            if (String.isBlank(qr.Transaction_Id__c)) {
                return new List<RI_RMPrismService.QuoteStatusResponse>();
            }
            return RI_RMPrismService.getQuoteStatusResults(qr);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Gets full quote results from Prism.
     * makeCallout=true: fresh call to Prism. false: read from stored Rating_Response__c.
     */
    @AuraEnabled
    public static List<RI_RMPrismService.QuoteResultFlattenedResponse> getQuoteResults(
        String quoteRequestId,
        Boolean makeCallout
    ) {
        try {
            Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);

            // Cache-only path — never call Prism. Returns [] when nothing cached yet.
            if (!makeCallout) {
                if (String.isNotBlank(qr.Rating_Response__c)) {
                    return (List<RI_RMPrismService.QuoteResultFlattenedResponse>) JSON.deserialize(
                        qr.Rating_Response__c,
                        List<RI_RMPrismService.QuoteResultFlattenedResponse>.class
                    );
                }
                return new List<RI_RMPrismService.QuoteResultFlattenedResponse>();
            }

            List<RI_RMPrismService.QuoteResultFlattenedResponse> results = RI_RMPrismService.getQuoteResult(qr);

            // Persist results via @Future
            RI_RMQuoteResultHelper.updateQuoteRequestWithResults(qr.Id, JSON.serialize(results));

            return results;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Creates Proposed_Carrier__c records for selected carriers.
     */
    @AuraEnabled
    public static void saveQuotes(String quoteRequestId, List<String> selectedCarrierCodes) {
        try {
            RI_RMQuoteResultHelper.createProposedCarriers(quoteRequestId, selectedCarrierCodes);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // ── Proposed Carriers (Quotes View) ──

    /**
     * Returns Proposed_Carrier__c records for a policy (manual + saved quotes).
     */
    @AuraEnabled
    public static List<Proposed_Carrier__c> getProposedCarriersForPolicy(String policyId) {
        try {
            return RI_RatingMasterSelector.queryProposedCarriersForPolicy(policyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // ── Asset Integration ──

    /**
     * Lists all vehicle or driver assets for the account tied to this quote request.
     */
    @AuraEnabled
    public static List<sObject> getAllAssetsByType(Id quoteRequestId, String assetType) {
        try {
            return RI_RMAssetService.getAllAssetsByType(quoteRequestId, assetType);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Prepopulates form questions with data from a specific Vehicle or Driver asset.
     */
    @AuraEnabled
    public static RI_RMAssetService.PopulatedQuestionWrapper populateQuestionsWithAsset(
        Id quoteRequestId,
        String assetId,
        List<RI_RMQuestionWrapper> questions
    ) {
        try {
            return RI_RMAssetService.populateQuestionsWithAsset(quoteRequestId, assetId, questions);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Gets policy ID and Fenris lookup status for asset lookup.
     */
    @AuraEnabled
    public static Map<String, String> getPolicyData(Id quoteRequestId) {
        try {
            return RI_RMAssetService.getPolicyData(quoteRequestId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Validates all headers have required questions answered. Returns list of incomplete header API names.
     */
    @AuraEnabled
    public static List<String> validateAllHeaders(String quoteRequestId, String headerApiNamesJson) {
        try {
            List<String> headerApiNames = (List<String>) JSON.deserialize(headerApiNamesJson, List<String>.class);
            return RI_RatingMasterQuestionService.validateAllHeaders(quoteRequestId, headerApiNames);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Posts the user's latest answers to Phoenix /validations. Returns the input
     * questions decorated with validationFailedMessage on each failed item; an
     * unchanged list (no failures) means all answers are valid. No DML — safe to
     * call from the LWC before saveAnswers without triggering "uncommitted work
     * pending" on the subsequent callout.
     */
    @AuraEnabled(cacheable=false)
    public static List<RI_RMQuestionWrapper> validateAnswers(
        String quoteRequestId,
        String category,
        String answeredQuestionsJson
    ) {
        try {
            List<RI_RMQuestionWrapper> answeredQuestions = (List<RI_RMQuestionWrapper>) JSON.deserialize(
                answeredQuestionsJson,
                List<RI_RMQuestionWrapper>.class
            );
            return RI_RatingMasterQuestionService.validateAnswers(quoteRequestId, category, answeredQuestions);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Runs Fenris lookup to discover vehicles/drivers for the policy's account.
     */
    @AuraEnabled
    public static Boolean lookupAssetDetails(String policyId) {
        try {
            return RI_Lookup_Service.lookupDetails(policyId);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * Async kickoff for prefill APIs after the multi-confirm modal saves Risk
     * Addresses. Branches per LOB inside RI_Lookup_Service: AUTO → vehicle/driver
     * prefill, HOME/FLOOD → property prefill. Sources the request address from
     * the policy's Risk Address (NOT Account shipping) so the user's confirmed
     * edits actually drive the prefill call. Same-address Home+Flood pairs are
     * deduped to one property fetch by the service. Returns immediately — work
     * runs in @Future so the LWC can transition into the quoting workspace.
     */
    @AuraEnabled
    public static void triggerAddressBasedPrefill(List<String> policyIds) {
        try {
            if (policyIds == null || policyIds.isEmpty()) {
                return;
            }
            Set<Id> ids = new Set<Id>();
            for (String pid : policyIds) {
                if (String.isNotBlank(pid)) {
                    ids.add((Id) pid);
                }
            }
            if (ids.isEmpty()) {
                return;
            }
            RI_Lookup_Service.lookupForPoliciesAsync(ids);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // ── Carrier Credential Management (used by ri_credentialModal) ──

    /**
     * Single round-trip used when the credential modal opens. Returns dynamic labels resolved
     * from Carrier_Credential_Management__mdt (state+LOB priority + Is_Default__c fallback) plus
     * the existing credential row for this scope when one exists (password decrypted server-side).
     */
    @AuraEnabled
    public static RI_RatingMasterDTO.CredentialContext getCredentialContext(
        String carrierCode,
        String carrierName,
        String state,
        String policyType
    ) {
        try {
            return RI_RMCredentialService.getContext(carrierCode, carrierName, state, policyType);
        } catch (Exception e) {
            throw buildAuraException(e);
        }
    }

    @AuraEnabled
    public static void saveCredential(RI_RMCredentialPayload payload) {
        try {
            RI_RMCredentialService.save(payload);
        } catch (Exception e) {
            throw buildAuraException('saveCredential', e);
        }
    }

    @AuraEnabled
    public static void updateCredential(RI_RMCredentialPayload payload) {
        try {
            RI_RMCredentialService.updateCredential(payload);
        } catch (Exception e) {
            throw buildAuraException('updateCredential', e);
        }
    }

    private static AuraHandledException buildAuraException(Exception e) {
        return buildAuraException('getCredentialContext', e);
    }

    private static AuraHandledException buildAuraException(String label, Exception e) {
        String userMsg = e == null || String.isBlank(e.getMessage())
            ? 'Something went wrong. Please try again.'
            : e.getMessage();
        String causeType = e == null ? 'null' : e.getTypeName();
        String diagnostic = '[' + label + '] ' + causeType + ': ' + userMsg;
        System.debug(
            LoggingLevel.ERROR,
            'RI_RatingMasterController ' + diagnostic + '\n' + (e == null ? '' : e.getStackTraceString())
        );
        AuraHandledException aex = new AuraHandledException(userMsg);
        aex.setMessage(userMsg);
        return aex;
    }
}

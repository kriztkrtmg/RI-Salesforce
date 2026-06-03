/**
 * @description Orchestration layer for the Appointment Request API create flow (§2–§4, §7.2).
 *
 * Responsibilities (in order):
 *   1. Resolve the agent from `Account.AH_User_Id__c` (→ 404 AGENT_NOT_FOUND).
 *   2. Resolve + validate the carrier Account (Carrier record type,
 *      Agent_Visibility__c = true) (→ 404 CARRIER_NOT_FOUND).
 *   3. Idempotency check via `RI_ApptRequestIdempotencyService`
 *      (→ 200 replay or 409 conflict, both surfaced from the endpoint).
 *   4. Insert `Request__c` with the server-set defaults mirrored from
 *      `RI_RNQ_Service.appointmentRequestRecordBuilder` (Creation_Source__c =
 *      'External API', Agent_Name__c = integration user). The AfterInsert
 *      trigger (`RI_Request.handleAppointmentInsert`) spawns the companion
 *      `Appointment__c` — this service never inserts it directly.
 *   5. Re-query the companion `Appointment__c` by `Request__c`.
 *   6. Insert ONE `Callback__c` subscription for appointment.status_changed.
 *   7. Build the response DTO.
 *
 * `with sharing` — the integration user's record access governs every DML/SOQL.
 */
public with sharing class RI_AppointmentRequestService {
    private static final String CARRIER_RECORD_TYPE = 'Carrier_Broker_Billing_Company';
    private static final String CREATION_SOURCE_EXTERNAL_API = 'External API';
    private static final String EVENT_APPOINTMENT_STATUS_CHANGED = 'appointment.status_changed';
    private static final String TRIGGER_FIELD = 'Carrier_Appointment_Status__c';
    private static final String SIGNATURE_HMAC = 'HMAC-SHA256';
    private static final String SELF_LINK_BASE = '/api/v1/markets/appointment-requests/';
    private static final String APPOINTMENT_LINK_BASE = '/api/v1/markets/appointments/';

    /**
     * @description Result of a create call: the response payload plus whether the request was an
     *              idempotent replay (so the endpoint can choose 200 vs 201). Keeping the
     *              replay decision in the service means the idempotency check runs exactly once.
     */
    public class CreateResult {
        public RI_AppointmentRequestResponseDTO data;
        public Boolean isReplay;

        /**
         * @description Construct a create result.
         * @param data      Response payload DTO.
         * @param isReplay  True when this was an idempotent replay (→ 200), false for a fresh create (→ 201).
         */
        public CreateResult(RI_AppointmentRequestResponseDTO data, Boolean isReplay) {
            this.data = data;
            this.isReplay = isReplay;
        }
    }

    /**
     * @description Create (or idempotently replay) an appointment request. The idempotency check
     *              runs once here and its outcome is reflected in the returned `isReplay` flag so
     *              the endpoint never has to re-run it.
     * @param body     Validated create request DTO.
     * @param rawBody  Raw request body text, used to compute the idempotency body hash so the
     *                 fingerprint reflects exactly what the partner sent.
     * @return         CreateResult: response DTO + replay flag.
     * @throws RI_ApiRequestValidator.ValidationException  404 (agent/carrier not found) or
     *                                                      409 (idempotency conflict).
     */
    public static CreateResult createAppointmentRequest(RI_AppointmentRequestCreateDTO body, String rawBody) {
        Logger.info('Creating appointment request for source=' + body.source + ', agentId=' + body.agentId);
        Account agent = resolveAgent(body.agentId);
        Account carrier = resolveCarrier(body.carrierId);
        Logger.debug('Resolved agent ' + agent.Id + ' and carrier ' + carrier.Id);
        enforceCallbackHostAllowlist(body.source, body.statusCallbackUrl);

        String compositeKey = RI_ApptRequestIdempotencyService.buildCompositeKey(body.source, body.externalRequestId);
        String bodyHash = RI_ApptRequestIdempotencyService.computeBodyHash(rawBody);

        RI_ApptRequestIdempotencyService.CheckResult idempotency = RI_ApptRequestIdempotencyService.check(
            compositeKey,
            bodyHash
        );
        if (idempotency.outcome == RI_ApptRequestIdempotencyService.Outcome.REPLAY) {
            Logger.info(
                'Idempotent replay for compositeKey=' + compositeKey + '; reusing request ' + idempotency.existing.Id
            );
            return new CreateResult(buildResponse(idempotency.existing.Id), true);
        }

        Request__c request = buildRequest(body, agent, carrier, compositeKey, bodyHash);

        // Atomic create: the Request__c, its trigger-spawned companion Appointment__c, and the
        // status callback subscription must all land together. If any step fails, roll the whole
        // thing back so we never leave a half-created request (and never return a partial 201).
        Savepoint sp = Database.setSavepoint();
        try {
            insert request;
            Logger.info('Inserted Request__c ' + request.Id + ' (compositeKey=' + compositeKey + ')');

            // The AfterInsert trigger creates the companion Appointment__c synchronously
            // in this transaction; re-query it for the response and the callback link.
            Appointment__c appointment = queryCompanionAppointment(request.Id);
            if (appointment == null) {
                // The companion Appointment__c is mandatory. A Request__c without it (and without
                // its status callback) is a broken half-created state, so fail the whole create.
                throw new RI_ServiceException('Companion Appointment__c was not created for Request__c ' + request.Id);
            }

            insert buildCallback(body, appointment.Id);
            Logger.info('Registered status_changed callback for companion appointment ' + appointment.Id);

            return new CreateResult(buildResponse(request.Id), false);
        } catch (Exception e) {
            Database.rollback(sp);
            Logger.error('Appointment request create failed; rolled back all changes: ' + e.getMessage(), e);
            throw e;
        }
    }

    /**
     * @description Resolve the external agent id to an Account, or throw 404.
     * @param agentId  External agent id matching `Account.AH_User_Id__c`.
     * @return         The matching agent Account (Id, Name, AH_User_Id__c).
     * @throws RI_ApiRequestValidator.ValidationException  404 when no Account matches.
     */
    private static Account resolveAgent(String agentId) {
        List<Account> agents = [
            SELECT Id, Name, AH_User_Id__c
            FROM Account
            WHERE AH_User_Id__c = :agentId
            LIMIT 1
        ];
        if (agents.isEmpty()) {
            Logger.warn('Agent not found for agentId: ' + agentId);
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.NOT_FOUND,
                'Agent not found for agentId: ' + agentId
            );
        }
        return agents[0];
    }

    /**
     * @description Resolve and validate the carrier Account: must be the Carrier/Broker/Billing
     *              Company record type and visible to agents (Agent_Visibility__c = true).
     * @param carrierId  Salesforce Account Id of the carrier (shape already validated).
     * @return           The matching carrier Account (Id, Name).
     * @throws RI_ApiRequestValidator.ValidationException  404 when no visible carrier matches.
     */
    private static Account resolveCarrier(String carrierId) {
        Id carrierRecordTypeId = Account.SObjectType.getDescribe()
            .getRecordTypeInfosByDeveloperName()
            .get(CARRIER_RECORD_TYPE)
            .getRecordTypeId();

        List<Account> carriers = [
            SELECT Id, Name
            FROM Account
            WHERE Id = :carrierId AND RecordTypeId = :carrierRecordTypeId AND Agent_Visibility__c = TRUE
            LIMIT 1
        ];
        if (carriers.isEmpty()) {
            Logger.warn('Carrier not found or not visible for carrierId: ' + carrierId);
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.NOT_FOUND,
                'Carrier not found or not visible for carrierId: ' + carrierId
            );
        }
        return carriers[0];
    }

    /**
     * @description SSRF guard (spec §7): reject a callback URL whose host is not in the partner's
     *              registered allowlist before any DML. The allowlist is the comma-separated
     *              `RNG_Partner_Secret__mdt.Host_Allowlist__c` resolved by source.
     *
     *              Fail-open when no partner config exists for the source OR its allowlist is blank
     *              — consistent with `assertAuthorizedForSource` being stubbed today and keeping the
     *              feature deployable ahead of partner-config seeding. Tighten to fail-closed once
     *              partner configs are provisioned (see README follow-ups).
     * @param source       Validated source string.
     * @param callbackUrl  Partner callback URL (already validated as HTTPS by the validator).
     * @throws RI_ApiRequestValidator.ValidationException  400 when a configured allowlist does not
     *                                                      include the callback URL's host.
     */
    private static void enforceCallbackHostAllowlist(String source, String callbackUrl) {
        if (String.isBlank(source) || String.isBlank(callbackUrl)) {
            return;
        }
        String allowlist = null;
        for (RNG_Partner_Secret__mdt partner : [
            SELECT Host_Allowlist__c
            FROM RNG_Partner_Secret__mdt
            WHERE Source__c = :source
            LIMIT 1
        ]) {
            allowlist = partner.Host_Allowlist__c;
        }
        if (String.isBlank(allowlist)) {
            // No partner config or no configured hosts → fail-open (see method doc).
            return;
        }

        String host;
        try {
            host = new Url(callbackUrl).getHost().toLowerCase();
        } catch (Exception e) {
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'statusCallbackUrl is not a parseable URL'
            );
        }

        Set<String> allowedHosts = new Set<String>();
        for (String entry : allowlist.split(',')) {
            if (String.isNotBlank(entry)) {
                allowedHosts.add(entry.trim().toLowerCase());
            }
        }
        if (!allowedHosts.contains(host)) {
            Logger.warn('Callback host "' + host + '" not in allowlist for source: ' + source);
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'statusCallbackUrl host is not in the registered allowlist for source: ' + source
            );
        }
    }

    /**
     * @description Build the Request__c to insert. Field defaulting mirrors
     *              `RI_RNQ_Service.appointmentRequestRecordBuilder`; this API overrides
     *              Creation_Source__c to 'External API' and sets Agent_Name__c to the
     *              integration (running) user. State_Applied_For__c / Target_LOB__c are
     *              joined to the semicolon multipicklist format.
     * @param body          Validated request DTO.
     * @param agent         Resolved agent Account.
     * @param carrier       Resolved carrier Account.
     * @param compositeKey  Per-source composite idempotency key (null when not supplied).
     * @param bodyHash      SHA-256 hex of the normalized body.
     * @return              Un-inserted Request__c.
     */
    private static Request__c buildRequest(
        RI_AppointmentRequestCreateDTO body,
        Account agent,
        Account carrier,
        String compositeKey,
        String bodyHash
    ) {
        Request__c request = new Request__c();
        request.Request_Type__c = 'Carrier Appointment';
        request.Request_Subtype__c = 'Appointment';
        request.Priority__c = 'Medium';
        request.Carrier_Appointment_Status__c = 'Not Started';
        request.Creation_Source__c = CREATION_SOURCE_EXTERNAL_API;
        request.Source__c = body.source;
        request.Agent__c = agent.Id;
        request.Agent_Name__c = UserInfo.getUserId();
        request.Carrier_Name__c = carrier.Id;
        request.State_Applied_For__c = String.join(body.statesAppliedFor, ';');
        request.Target_LOB__c = String.join(body.targetLOBs, ';');
        request.Why_do_you_need_this_carrier__c = body.whyDoYouNeedThisCarrier;
        request.Type_of_target_client__c = body.typeOfTargetClient;
        request.Targeting_any_specific_area__c = body.targetingSpecificAreas;
        request.Expected_Policies_Bound_per_Month__c = body.expectedPoliciesBoundPerMonth;
        if (String.isNotBlank(compositeKey)) {
            request.External_Request_Id__c = compositeKey;
            request.Idempotency_Body_Hash__c = bodyHash;
        }
        return request;
    }

    /**
     * @description Re-query the companion Appointment__c the AfterInsert trigger created.
     * @param requestId  Id of the just-inserted Request__c.
     * @return           The companion Appointment__c, or null if the trigger created none
     *                   (defensive; the API guarantees the four trigger conditions).
     */
    private static Appointment__c queryCompanionAppointment(Id requestId) {
        List<Appointment__c> appointments = [
            SELECT Id, Name, Carrier_Appointment_Status__c, State__c, Due_Date__c
            FROM Appointment__c
            WHERE Request__c = :requestId
            LIMIT 1
        ];
        return appointments.isEmpty() ? null : appointments[0];
    }

    /**
     * @description Build the single Callback__c subscription for appointment.status_changed
     *              on the companion appointment (§7.2).
     * @param body           Validated request DTO (source, statusCallbackUrl, externalRequestId).
     * @param appointmentId  Companion Appointment__c Id to watch.
     * @return               Un-inserted Callback__c.
     */
    private static Callback__c buildCallback(RI_AppointmentRequestCreateDTO body, Id appointmentId) {
        Callback__c callback = new Callback__c();
        callback.Target_Object__c = 'Appointment__c';
        callback.Target_Record_Id__c = appointmentId;
        callback.Source__c = body.source;
        callback.Event_Type__c = EVENT_APPOINTMENT_STATUS_CHANGED;
        callback.Trigger_Field__c = TRIGGER_FIELD;
        callback.Callback_URL__c = body.statusCallbackUrl;
        callback.Signature_Scheme__c = SIGNATURE_HMAC;
        callback.External_Reference_Id__c = body.externalRequestId;
        callback.Active__c = true;
        callback.Status__c = 'Pending';
        return callback;
    }

    /**
     * @description Hydrate the response DTO by re-reading the Request__c, its agent/carrier, and
     *              the companion Appointment__c. Used for both fresh creates and idempotent replays.
     * @param requestId  Id of the created or replayed Request__c.
     * @return           Fully populated response DTO.
     */
    private static RI_AppointmentRequestResponseDTO buildResponse(Id requestId) {
        Request__c request = [
            SELECT
                Id,
                Name,
                Status__c,
                CreatedDate,
                Agent__c,
                Agent__r.AH_User_Id__c,
                Carrier_Name__c,
                Carrier_Name__r.Name
            FROM Request__c
            WHERE Id = :requestId
            LIMIT 1
        ];

        Appointment__c appointment = queryCompanionAppointment(requestId);

        RI_AppointmentRequestResponseDTO dto = new RI_AppointmentRequestResponseDTO();
        dto.id = request.Id;
        dto.name = request.Name;
        dto.status = request.Status__c;
        dto.createdAt = formatInstant(request.CreatedDate);

        RI_AppointmentRequestResponseDTO.AgentRef agentRef = new RI_AppointmentRequestResponseDTO.AgentRef();
        agentRef.id = request.Agent__c;
        agentRef.ahUserId = request.Agent__r != null ? request.Agent__r.AH_User_Id__c : null;
        dto.agent = agentRef;

        RI_AppointmentRequestResponseDTO.CarrierRef carrierRef = new RI_AppointmentRequestResponseDTO.CarrierRef();
        carrierRef.id = request.Carrier_Name__c;
        carrierRef.name = request.Carrier_Name__r != null ? request.Carrier_Name__r.Name : null;
        dto.carrier = carrierRef;

        RI_AppointmentRequestResponseDTO.Links links = new RI_AppointmentRequestResponseDTO.Links();
        links.self = SELF_LINK_BASE + request.Id;

        if (appointment != null) {
            RI_AppointmentRequestResponseDTO.AppointmentRef apptRef = new RI_AppointmentRequestResponseDTO.AppointmentRef();
            apptRef.id = appointment.Id;
            apptRef.name = appointment.Name;
            apptRef.carrierAppointmentStatus = appointment.Carrier_Appointment_Status__c;
            apptRef.states = splitStates(appointment.State__c);
            apptRef.dueDate = appointment.Due_Date__c == null ? null : String.valueOf(appointment.Due_Date__c);
            dto.appointment = apptRef;
            links.appointment = APPOINTMENT_LINK_BASE + appointment.Id;
        }

        dto.links = links;
        return dto;
    }

    /**
     * @description Split a semicolon-delimited multipicklist state string into a list, dropping blanks.
     * @param raw  Raw State__c value (e.g. 'GA;FL'); null/blank yields an empty list.
     * @return     List of trimmed state codes.
     */
    private static List<String> splitStates(String raw) {
        List<String> result = new List<String>();
        if (String.isBlank(raw)) {
            return result;
        }
        for (String part : raw.split(';')) {
            if (String.isNotBlank(part)) {
                result.add(part.trim());
            }
        }
        return result;
    }

    /**
     * @description Format a DateTime as an ISO-8601 UTC instant (e.g. 2026-05-26T18:42:11Z).
     * @param value  DateTime to format; null yields null.
     * @return       ISO-8601 UTC string, or null.
     */
    private static String formatInstant(Datetime value) {
        if (value == null) {
            return null;
        }
        return value.formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
    }
}

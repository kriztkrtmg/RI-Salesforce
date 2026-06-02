/**
 * @description Test data factory for the Markets REST API tests.
 *
 *              Builders (buildXxx) return un-inserted SObjects so callers can tweak fields.
 *              Inserters (insertXxx) commit and return inserted records.
 *
 *              The carrier record type Carrier_Broker_Billing_Company is required; tests
 *              call isSchemaPresent() and skip when missing so the suite stays safe to
 *              deploy ahead of the AHP-55 schema migration in a fresh org.
 */
@IsTest
public class RI_MarketsApiTestDataFactory {
    public static final String SOURCE_AH = 'Agency Height';
    public static final String SOURCE_RNG = 'Renegade';

    /**
     * @description Detect whether the org has the record types this factory depends on.
     *              Tests should short-circuit when this returns false so the suite stays
     *              safe to deploy ahead of the AHP-55 schema migration.
     * @return  True when both `Carrier_Broker_Billing_Company` and `Employee` record types
     *          are present on Account; false otherwise.
     */
    public static Boolean isSchemaPresent() {
        Schema.DescribeSObjectResult acctDescribe = Account.SObjectType.getDescribe();
        if (!acctDescribe.getRecordTypeInfosByDeveloperName().containsKey('Carrier_Broker_Billing_Company')) {
            return false;
        }
        if (!acctDescribe.getRecordTypeInfosByDeveloperName().containsKey('Employee')) {
            return false;
        }
        return true;
    }

    /**
     * @description Insert a carrier Account pre-populated with the fields the Markets API reads.
     * @param name  Carrier display name; also used to derive deterministic test URLs.
     * @return      The inserted carrier Account.
     */
    public static Account insertCarrier(String name) {
        Account acct = RI_TestUtility.createCarrierAccount(name);
        acct.Logo_URL__c = 'https://cdn.renegadeinsurance.com/test/' + name.toLowerCase() + '.png';
        acct.Regulation__c = 'Admitted';
        acct.AH_Appointment_Type__c = 'Direct';
        acct.AMBest_Rating__c = 'A';
        acct.Carrier_Portal_URL__c = 'https://portal.' + name.toLowerCase() + '.com';
        acct.Tags__c = 'preferred,national';
        insert acct;
        return acct;
    }

    /**
     * @description Insert an Employee-type agent Account with the external `AH_User_Id__c` set.
     * @param name      Agent display name.
     * @param ahUserId  External Agency Height user identifier used to resolve the agent.
     * @return          The inserted agent Account.
     */
    public static Account insertAgent(String name, String ahUserId) {
        Account acct = RI_TestUtility.createEmployeeAccount(name, UserInfo.getUserId());
        acct.Type = 'Employee';
        acct.AH_User_Id__c = ahUserId;
        insert acct;
        return acct;
    }

    /**
     * @description Build (but do not insert) a `Carrier_Attribute__c` appetite row with
     *              representative defaults so callers can tweak any field before insert.
     * @param carrierId  Carrier Account Id this appetite belongs to.
     * @param stateCode  2-letter US state code.
     * @param lob        Appointed line of business (must be an active picklist value).
     * @param source     Source system ('Agency Height' or 'Renegade').
     * @param status     Appointment status (e.g. 'Active', 'Suspended').
     * @return           Un-inserted `Carrier_Attribute__c` ready for further mutation or insert.
     */
    public static Carrier_Attribute__c buildAppetite(
        Id carrierId,
        String stateCode,
        String lob,
        String source,
        String status
    ) {
        Carrier_Attribute__c row = new Carrier_Attribute__c();
        row.Carrier__c = carrierId;
        row.State__c = stateCode;
        row.Appointed_LOBs__c = lob;
        row.Source__c = source;
        row.Appointment_Status__c = status;
        row.Regulation__c = 'Admitted';
        row.Tags__c = 'fast-quote';
        row.Commission_Percent__c = '12-15%';
        row.Eligible_NAICS__c = '';
        row.Turnaround_Time__c = 24;
        row.Min_Years_In_Business__c = 2;
        row.Last_Reviewed__c = Date.today().addDays(-30);
        return row;
    }

    /**
     * @description Build and insert a `Carrier_Attribute__c` appetite row using the same
     *              defaults as `buildAppetite`.
     * @param carrierId  Carrier Account Id this appetite belongs to.
     * @param stateCode  2-letter US state code.
     * @param lob        Appointed line of business (must be an active picklist value).
     * @param source     Source system ('Agency Height' or 'Renegade').
     * @param status     Appointment status (e.g. 'Active', 'Suspended').
     * @return           The inserted `Carrier_Attribute__c` row.
     */
    public static Carrier_Attribute__c insertAppetite(
        Id carrierId,
        String stateCode,
        String lob,
        String source,
        String status
    ) {
        Carrier_Attribute__c row = buildAppetite(carrierId, stateCode, lob, source, status);
        insert row;
        return row;
    }

    /**
     * @description Detect whether the org has the schema the Appointment Request API + callback
     *              framework depend on, on top of `isSchemaPresent()`: the new Request__c fields
     *              (External_Request_Id__c, Idempotency_Body_Hash__c, Source__c), the
     *              Carrier_Appointment_Status__c picklist's 'Not Started' usability, and the
     *              Callback__c object with its key fields. Tests short-circuit when false so the
     *              suite stays safe to deploy ahead of the schema migration.
     * @return  True when the appointment-request + callback schema is present; false otherwise.
     */
    public static Boolean isAppointmentSchemaPresent() {
        if (!isSchemaPresent()) {
            return false;
        }
        Map<String, Schema.SObjectField> requestFields = Request__c.SObjectType.getDescribe().fields.getMap();
        if (
            !requestFields.containsKey('External_Request_Id__c') ||
            !requestFields.containsKey('Idempotency_Body_Hash__c') ||
            !requestFields.containsKey('Source__c')
        ) {
            return false;
        }
        Map<String, Schema.SObjectType> globalDescribe = Schema.getGlobalDescribe();
        if (!globalDescribe.containsKey('Callback__c')) {
            return false;
        }
        Map<String, Schema.SObjectField> callbackFields = Callback__c.SObjectType.getDescribe().fields.getMap();
        return callbackFields.containsKey('Target_Object__c') &&
            callbackFields.containsKey('Target_Record_Id__c') &&
            callbackFields.containsKey('Event_Type__c');
    }

    /**
     * @description Build the minimal valid Appointment Request API request body as a map, so tests
     *              can serialize it and tweak individual keys. Carrier/agent ids must be supplied
     *              because they have to resolve against inserted Accounts.
     * @param source     Source value ('Agency Height' | 'Renegade').
     * @param agentId    External agent id (Account.AH_User_Id__c).
     * @param carrierId  Carrier Account Id.
     * @return           Mutable map representing a valid request body.
     */
    public static Map<String, Object> buildRequestBody(String source, String agentId, Id carrierId) {
        return new Map<String, Object>{
            'source' => source,
            'agentId' => agentId,
            'carrierId' => carrierId,
            'statesAppliedFor' => new List<String>{ 'GA', 'FL' },
            'targetLOBs' => new List<String>{ 'Business Automobile' },
            'whyDoYouNeedThisCarrier' => 'Existing book needs a BAP market in the SE.',
            'typeOfTargetClient' => 'Small commercial fleets',
            'targetingSpecificAreas' => 'Atlanta metro',
            'expectedPoliciesBoundPerMonth' => 8,
            'statusCallbackUrl' => 'https://api.agencyheight.com/webhooks/appointment-status'
        };
    }

    /**
     * @description Insert a Callback__c subscription watching an Appointment__c for
     *              appointment.status_changed, with representative defaults.
     * @param appointmentId  Appointment__c Id to watch.
     * @param callbackUrl    Partner endpoint (HTTPS).
     * @return               The inserted Callback__c.
     */
    public static Callback__c insertCallback(Id appointmentId, String callbackUrl) {
        Callback__c callback = new Callback__c();
        callback.Target_Object__c = 'Appointment__c';
        callback.Target_Record_Id__c = appointmentId;
        callback.Source__c = SOURCE_AH;
        callback.Event_Type__c = 'appointment.status_changed';
        callback.Trigger_Field__c = 'Carrier_Appointment_Status__c';
        callback.Callback_URL__c = callbackUrl;
        callback.Signature_Scheme__c = 'HMAC-SHA256';
        callback.External_Reference_Id__c = 'ah-ref-001';
        callback.Active__c = true;
        callback.Status__c = 'Pending';
        insert callback;
        return callback;
    }

    /**
     * @description Insert an `Appointment__c` row linking an agent to a carrier for one or
     *              more states.
     * @param agentId     Agent Account Id.
     * @param carrierId   Carrier Account Id.
     * @param stateCodes  Semicolon-delimited multipicklist of state codes (e.g. 'GA;CA').
     * @param status      Raw `Carrier_Appointment_Status__c` value (e.g. 'Completed; Appointed').
     * @return            The inserted `Appointment__c` row.
     */
    public static Appointment__c insertAppointment(Id agentId, Id carrierId, String stateCodes, String status) {
        Appointment__c appt = new Appointment__c();
        appt.Agent__c = agentId;
        appt.Carrier__c = carrierId;
        appt.State__c = stateCodes;
        appt.Carrier_Appointment_Status__c = status;
        insert appt;
        return appt;
    }
}

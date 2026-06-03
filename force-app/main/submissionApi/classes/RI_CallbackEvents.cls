/**
 * @description Canonical event-type constants for the callback layer. One
 *              source of truth so call sites, handlers, tests, and CMT seed
 *              rows all reference the same string and a typo can't silently
 *              break routing.
 *
 *              Names use **past tense** — events represent something that
 *              already happened, mirroring the receiver-side convention used
 *              by Stripe (`invoice.created`), GitHub (`issue.opened`), etc.
 *
 *              When adding a new event type:
 *              1. Add a constant here.
 *              2. Implement the handler (extending RI_CallbackEventHandlerBase).
 *              3. Add a row to RI_Callback_Event_Handler__mdt mapping the
 *                 constant value to the handler class.
 *              4. The scheduling call site (RI_CapIngestService, future
 *                 PATCH/DELETE handlers) uses the new constant.
 */
public class RI_CallbackEvents {
    /** Fired when POST /api/v2/cap creates a new Submission. */
    public static final String SUBMISSION_CREATED = 'SUBMISSION.CREATED';

    /** Fired when PATCH /api/v2/cap/submissions/{id} updates a Submission. */
    public static final String SUBMISSION_UPDATED = 'SUBMISSION.UPDATED';

    /** Fired when DELETE /api/v2/cap/submissions/{id} removes a Submission. */
    public static final String SUBMISSION_DELETED = 'SUBMISSION.DELETED';

    /** Fired when a UW claims a submission (RI_Submission_Policy_Status__c → Claimed). */
    public static final String SUBMISSION_CLAIMED = 'SUBMISSION.CLAIMED';

    /** Fired when a UW requests additional info / documents (→ Info Needed). */
    public static final String SUBMISSION_INFO_REQUESTED = 'SUBMISSION.INFO_REQUESTED';

    /** Fired when UW delivers quotes back to the agent (→ Quotes Sent). */
    public static final String SUBMISSION_QUOTE_SENT = 'SUBMISSION.QUOTE_SENT';

    /** Fired when an agent submits a bind request and UW acknowledges (→ Bind Requested). */
    public static final String SUBMISSION_BIND_REQUESTED = 'SUBMISSION.BIND_REQUESTED';

    /** Fired when payment is confirmed and the policy is bound (→ Bound). */
    public static final String SUBMISSION_BOUND = 'SUBMISSION.BOUND';

    /** Fired when a submission is marked lost on SF (→ Lost). */
    public static final String SUBMISSION_LOST = 'SUBMISSION.LOST';

    /** Fired when a submission is marked expired on SF (→ Expired). */
    public static final String SUBMISSION_EXPIRED = 'SUBMISSION.EXPIRED';

    // Future parent types (placeholders for code review):
    // public static final String CARRIER_APPOINTMENT_CREATED = 'CARRIER_APPOINTMENT.CREATED';
    // public static final String CARRIER_APPOINTMENT_UPDATED = 'CARRIER_APPOINTMENT.UPDATED';
    // public static final String CARRIER_APPOINTMENT_DELETED = 'CARRIER_APPOINTMENT.DELETED';
}

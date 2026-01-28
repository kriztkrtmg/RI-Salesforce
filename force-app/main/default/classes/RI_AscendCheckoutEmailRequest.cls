/**
 * @description Request wrapper class for Ascend Checkout Email Chain invocable method.
 *              This is a top-level class to support Flow variable references.
 *              Contains the input parameters needed to send threaded emails.
 * @author Sumee
 * @date 2026-01-21
 */
public class RI_AscendCheckoutEmailRequest {
    /**
     * @description Billing record ID associated with the email
     */
    @InvocableVariable(label='Billing Record Id')
    public Id billingId;

    /**
     * @description Type of email to send: 'Initiated', 'Completed', or 'PaymentSuccessful'
     */
    @InvocableVariable(label='Email Type')
    public String emailType;

    /**
     * @description Policy record ID (optional, will use billing's policy if not provided)
     */
    @InvocableVariable(label='Policy Record Id')
    public Id policyId;

    /**
     * @description No-argument constructor required for Flow to instantiate this class.
     *              Flow will populate fields via @InvocableVariable annotations.
     */
    public RI_AscendCheckoutEmailRequest() {
        // Constructor body intentionally minimal - Flow handles field population
        this.billingId = null;
    }
}

/**
 * @description       : payload for outbound api.
 *                      ALL 3rd party that wants to use Enigma should use this payload to get encrypted credentials.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-09-2025
 **/
@SuppressWarnings('PMD.AvoidGlobalModifier')
global class RI_EnigmaRequestPayload {
    /** @description The agent ID for which to retrieve credentials. */
    global String agentId { get; set; }
    /** @description List of policy types to filter credentials by. */
    global List<String> policyTypes { get; set; }
    /** @description List of states to filter credentials by. */
    global List<String> states { get; set; }
    /** @description List of carrier codes to filter credentials by. */
    global List<String> carrierCodes { get; set; }
}

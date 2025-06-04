/**
 * @description Configuration class for the rating and quoting.
 * @author Christopher Thokar
 * @last modified on 06-04-2025
 */
public class RI_RNQ_Config {

	/**
	 * @description The URL for the Phoenix LOB.
	 */
	public static final String PHOENIX_LOB_URL = '/phoenix/api/v2/line-of-business/{0}/carriers';
	/**
	 * @description The state parameters.
	 */
	public static final String STATE_PARAMS = '?stateOrProvinceCode=';
	public static final List<String> INTEGRATION_TYPES = new List<String>{ 'EZLYNX', 'DIRECT' };

	/**
	 * @description The mapping of policy type to LOB.
	 */
	public static final Map<String, String> POLICY_TYPE_LOB_MAPPING = new Map<String, String>{
		'Homeowners' => 'HOME',
		'Personal Auto' => 'AUTO',
		'Flood' => 'FLOOD'
	};

	/**
	 * @description The mapping of appointment status to status.
	 */
	public static final Map<String, String> APPOINTMENT_STATUS_MAPPING = new Map<String, String>{
		
		'Completed; Appointed' => 'Appointed',
		'Completed; Just in Time Appointment' => 'Appointed',
		'Completed; Login Only Sent' => 'Appointed',

		'Applied' => 'In Progress',
		'Followed Up' => 'In Progress',
		'Initiated' => 'In Progress',
		'Not Started' => 'In Progress',
		
		'Applied for Termination' => 'Request Now',
		'Completed; Terminated' => 'Request Now',
		'Disregarded Request' => 'Request Now',
		'Internal Error Received While Applying' => 'Request Now',
		'No Response' => 'Request Now',
		'Not Applied' => 'Request Now',
		'Rejected' => 'Request Now',
		'Suspended' => 'Request Now'
	};
}

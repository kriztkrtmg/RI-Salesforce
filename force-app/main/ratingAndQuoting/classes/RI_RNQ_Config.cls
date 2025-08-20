public class RI_RNQ_Config {

	public static final String PHOENIX_LOB_URL = '/phoenix/api/v2/line-of-business/{0}/carriers';
	public static final String STATE_PARAMS = '?stateOrProvinceCode=';
	public static final List<String> INTEGRATION_TYPES = new List<String>{ 'EZLYNX', 'DIRECT' };

	public static final Map<String, String> POLICY_TYPE_LOB_MAPPING = new Map<String, String>{
		'Homeowners' => 'HOME',
		'Personal Auto' => 'AUTO',
		'Flood' => 'FLOOD'
	};

	public static final Map<String, String> LOB_POLICY_TYPE_MAPPING = new Map<String, String>{
		'HOME' => 'Homeowners',
		'AUTO' => 'Personal Auto',
		'FLOOD' => 'Flood'
	};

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

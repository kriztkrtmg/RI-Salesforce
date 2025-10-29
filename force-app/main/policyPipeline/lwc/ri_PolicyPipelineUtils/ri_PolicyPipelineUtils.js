import createLog from '@salesforce/apex/RI_PolicyPipelineExtractor.createLog';

export const tagColors = {
	"Fresh": { bg: '#c8f7c5', text: '#218c5a' },
	"Cross-sell": { bg: '#e1bee7', text: '#7b1fa2' },
	"Follow-up": { bg: '#fff9c4', text: '#f57f17' },
	"Late": { bg: '#ffcdd2', text: '#c62828' },
	"Win-back": { bg: '#bbdefb', text: '#1976d2' },
	"Recently Sold": { bg: '#d4edda', text: '#155724' }
};

export const statusColors = {
	"Pre-Qualification": { bg: '#e0f7fa', text: '#00796b' },
	"Quoting": { bg: '#e6f7b2', text: '#7a9a01' },
	"Submission to Carrier(s)": { bg: '#a1d2fa', text: '#0056b3' },
	"Proposal": { bg: '#c8f7c5', text: '#218c5a' },
	"Pending": { bg: '#d0f5e8', text: '#218c5a' },
	"Not Written (Not Sold)": { bg: '#f8bbd0', text: '#b71c5a' },
	"New": { bg: '#d1ecf1', text: '#0c5460' }
};

export const logInteraction = ({ actionName, policyId = null, sObjectType = 'VRNA__Policy__c', apiPath = 'Policy_Pipeline', numberOfRecords = 0, description = null }) => {
	const loggerDto = {
		action: actionName,
		sObjectType: sObjectType,
		apiPath: apiPath,
		description: description,
		policyId: policyId,
		numberOfRecords: numberOfRecords,
		status: 'Success'
	};
	createLog({ loggerDto });
}

/**
 * @description Formats policy label with Account Name and Coverage Type
 * @param {string} accountName - The account name
 * @param {string} coverageType - The coverage type (Policy Type)
 * @returns {string} Formatted label in format "Account Name - Coverage Type"
 * @example formatPolicyLabel("John Doe", "Auto") returns "John Doe - Auto"
 */
export const formatPolicyLabel = (accountName, coverageType) => {
	// Handle null/undefined values gracefully
	const account = accountName || '';
	const coverage = coverageType || '';

	// If both values exist, join with " - "
	if (account && coverage) {
		return `${account} - ${coverage}`;
	}

	// If only one value exists, return just that value
	return account || coverage;
}

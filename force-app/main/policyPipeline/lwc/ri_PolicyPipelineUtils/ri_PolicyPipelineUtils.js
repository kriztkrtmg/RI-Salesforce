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
	"Pre-Qualification": { bg: '#F9E4D2', text: '#D1412A' },
	"Quoting": { bg: '#FFF9C4', text: '#F57F17' },
	"Submission to Carrier(s)": { bg: '#BBDEFB', text: '#1976D2' },
	"Proposal": { bg: '#E1BEE7', text: '#7B1FA2' },
	"Pending": { bg: '#C8E6C9', text: '#2E7D32' },
	"Not Written (Not Sold)": { bg: '#FFB75D', text: '#8B4513' },
	"New": { bg: '#4CAF50', text: '#FFFFFF' }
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
export const formatPolicyLabel = (coverageType, expirationDate) => {
	// Handle null/undefined values gracefully
	const coverage = coverageType || '';
	const expiration = expirationDate || '';

	// If both values exist, join with " - "
	if (coverage && expiration) {
		return `${coverage} - ${expiration}`;
	}

	// If only one value exists, return just that value
	return coverage || expiration;
}

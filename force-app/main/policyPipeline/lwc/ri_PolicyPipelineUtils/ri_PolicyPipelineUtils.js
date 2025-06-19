import createLog from '@salesforce/apex/RI_PolicyPipelineExtractor.createLog';

export const tagColors = {
	"Fresh": "#3BB159",
	"Cross-sell": "#9747FF",
	"Follow-up": "#FFCC00",
	"Late": "#FF3B30",
	"Win-back": "#30A2FF"
};

export const logInteraction = ({ actionName, policyId = null, sObjectType = 'VRNA__Policy__c', apiPath = 'Policy_Pipeline', numberOfRecords = 0, description = null }) => {
	const loggerDto = {
		action: actionName,
		sObjectType: sObjectType,
		apiPath: apiPath,
		description: description,
		policyId: policyId,
		numberOfRecords: numberOfRecords,
		status: 'Success',
	};
	createLog({ loggerDto });
}

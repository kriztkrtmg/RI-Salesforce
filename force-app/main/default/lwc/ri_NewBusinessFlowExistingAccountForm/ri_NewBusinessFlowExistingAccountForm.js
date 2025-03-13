import { LightningElement, api } from 'lwc';

export default class Ri_NewBusinessFlowExistingAccountForm extends LightningElement {
    @api recordId;

    insuredAccountFilterCriteria = {
		criteria: [
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Individual_Account_Customer"
			},
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Individual_Account_Suspect_Prospect"
			},
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Business_Account_Customer"
			},
			{
				fieldPath: "RecordType.DeveloperName",
				operator: "eq",
				value: "Business_Account_Suspect_Prospect"
			}
		],
		filterLogic: "1 OR 2 OR 3 OR 4"
	};

}
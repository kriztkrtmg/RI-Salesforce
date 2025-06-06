import { LightningElement, wire, api } from 'lwc';
import getbydepartmentbypolicytype from '@salesforce/apex/RI_DocumentMapperController.getDocumentTypesByDepartmentByPolicyType';
export default class Ri_PolicyPipelineDocumentRequest extends LightningElement {

    @api rowId;
    @api department;
    @api policyType;
    documentRequestOptions = [];

    @wire(getbydepartmentbypolicytype, { sObjectType: 'VRNA__Policy__c', departmentType: '$department', policyType: '$policyType' })
    wiredDocumentTypes({ error, data }) {
        if (data) {
            this.documentRequestOptions = data.map((item) => ({
                label: item,
                value: item
            }));
        }
        else console.error("Error fetching Document Types:", error);
    }

}
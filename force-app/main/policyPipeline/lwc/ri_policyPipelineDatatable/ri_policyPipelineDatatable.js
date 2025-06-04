import LightningDatatable from 'lightning/datatable';
import policyPipelineTagCell from './ri_policyPipelineTagCell.html';
export default class PolicyPipelineDatatable extends LightningDatatable {
    static customTypes = {
        customTag: {
            template: policyPipelineTagCell,
            standardCellLayout: true,
            typeAttributes: ['tagValue']
        }
    };
}
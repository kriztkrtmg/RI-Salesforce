import LightningDatatable from 'lightning/datatable';
import renewalPipelineTagCell from './renewalPipelineTagCell.html';

export default class RenewalPipelineDatatable extends LightningDatatable {
    static customTypes = {
        customTag: {
            template: renewalPipelineTagCell,
            standardCellLayout: true,
            typeAttributes: [
                'tagValue',
                'riskCategory',
                'coverageRelatedRisk',
                'riskProfileRelatedRisk',
                'carrierRelatedRisk',
                'claimsRelatedRisk',
                'documentsRelatedRisk',
                'engagementRelatedRisk',
                'paymentRelatedRisk',
                'peopleRelatedRisk',
                'status',
                'expirationDate'
            ]
        }
    };
}
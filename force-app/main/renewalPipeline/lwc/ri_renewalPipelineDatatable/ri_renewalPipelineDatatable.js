import LightningDatatable from 'lightning/datatable';
import renewalPipelineTag from './ri_renewalPipelineTag.html';
import communicationCell from './ri_communicationCell.html';

export default class RI_RenewalPipelineDatatable extends LightningDatatable {
    static customTypes = {
        customTag: {
            template: renewalPipelineTag,
            standardCellLayout: true,
            typeAttributes: [
                'tagValue'
            ]
        },
        communicationCell: {
            template: communicationCell,
            standardCellLayout: true,
            typeAttributes: [
                'email',
                'phone'
            ]
        }
    };
}
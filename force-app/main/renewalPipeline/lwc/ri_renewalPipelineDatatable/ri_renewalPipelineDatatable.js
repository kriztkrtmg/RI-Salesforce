import LightningDatatable from 'lightning/datatable';
import renewalPipelineTag from './ri_renewalPipelineTag.html';
import quickActionCell from './ri_renewalPipelineQuickActionCell.html';

export default class RI_RenewalPipelineDatatable extends LightningDatatable {
    static customTypes = {
        customTag: {
            template: renewalPipelineTag,
            standardCellLayout: true,
            typeAttributes: [
                'tagValue'
            ]
        },
        quickActionCell: {
            template: quickActionCell,
            standardCellLayout: true,
            typeAttributes: [
                'rowId'
            ]
        }
    };
}
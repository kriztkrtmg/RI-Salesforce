import LightningDatatable from 'lightning/datatable';
import Ri_PolicyPipelineTagCell from './ri_PolicyPipelineTagCell.html';
import Ri_PolicyPipelineActionCell from './ri_PolicyPipelineActionCell.html';
import quickActionCell from './ri_PolicyPipelineQuickActionCell.html';
export default class Ri_PolicyPipelineDatatable extends LightningDatatable {
    static customTypes = {
        customTag: {
            template: Ri_PolicyPipelineTagCell,
            standardCellLayout: true,
            typeAttributes: ['tagValue']
        },
        customAction: {
            template: Ri_PolicyPipelineActionCell,
            standardCellLayout: true,
            typeAttributes: ['rowId', 'actionButtons']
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
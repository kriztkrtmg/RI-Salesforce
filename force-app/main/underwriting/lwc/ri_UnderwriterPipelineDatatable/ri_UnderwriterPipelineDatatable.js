import LightningDatatable from 'lightning/datatable';
import Ri_UnderwriterPipelineActionCell from './ri_UnderwriterPipelineActionCell.html';

export default class Ri_UnderwriterPipelineDatatable extends LightningDatatable {
    static customTypes = {
        customAction: {
            template: Ri_UnderwriterPipelineActionCell,
            standardCellLayout: true,
            typeAttributes: ['rowId', 'actionButtons']
        }
    };
}

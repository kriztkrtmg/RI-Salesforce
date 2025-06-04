import LightningDatatable from 'lightning/datatable';
import Ri_PolicyPipelineTagCell from './ri_PolicyPipelineTagCell.html';
export default class Ri_PolicyPipelineDatatable extends LightningDatatable {
    static customTypes = {
        customTag: {
            template: Ri_PolicyPipelineTagCell,
            standardCellLayout: true,
            typeAttributes: ['tagValue']
        }
    };
}
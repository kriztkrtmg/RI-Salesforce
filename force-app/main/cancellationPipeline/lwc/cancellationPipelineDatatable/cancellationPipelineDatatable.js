import LightningDatatable from 'lightning/datatable';
import cancellationPipelineTagCell from './cancellationPipelineTagCell.html';
export default class CancellationPipelineDatatable extends LightningDatatable {
    static customTypes = {
        customTag: {
            template: cancellationPipelineTagCell,
            standardCellLayout: true,
            typeAttributes: ['tagValue']
        }
    };
}
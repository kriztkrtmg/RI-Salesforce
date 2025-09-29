import LightningDatatable from 'lightning/datatable';
import Ri_PolicyPipelineTagCell from './ri_PolicyPipelineTagCell.html';
import Ri_PolicyPipelineActionCell from './ri_PolicyPipelineActionCell.html';
import Ri_PolicyPipelineStatusCell from './ri_PolicyPipelineStatusCell.html';
import communicationCell from './ri_PolicyPipelineCommunicationCell.html';

export default class Ri_PolicyPipelineDatatable extends LightningDatatable {
    static customTypes = {
        customTag: {
            template: Ri_PolicyPipelineTagCell,
            standardCellLayout: true,
            typeAttributes: ['tagValue']
        },
        customStatus: {
            template: Ri_PolicyPipelineStatusCell,
            standardCellLayout: true,
            typeAttributes: ['statusValue']
        },
        customAction: {
            template: Ri_PolicyPipelineActionCell,
            standardCellLayout: true,
            typeAttributes: ['rowId', 'actionButtons']
        },
        communicationButton: {
            template: communicationCell,
            standardCellLayout: false,
            typeAttributes: ['rowId']
        }
    };
}
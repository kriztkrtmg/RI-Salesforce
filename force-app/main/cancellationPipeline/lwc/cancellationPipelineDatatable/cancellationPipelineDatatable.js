/**
 * @description       : Cancellation Pipeline Datatable
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 07-29-2025
 * @last modified by  : Sumee
**/
import LightningDatatable from 'lightning/datatable';
import cancellationPipelineTagCell from './cancellationPipelineTagCell.html';
import cancellationPipelineStatusCell from './cancellationPipelineStatusCell.html';
import ri_CancellationPipelineActionCell from './ri_CancellationPipelineActionCell.html';
import communicationCell from './ri_cancellationPipelineCommunicationCell.html';

export default class CancellationPipelineDatatable extends LightningDatatable {
    static customTypes = {
        customTag: {
            template: cancellationPipelineTagCell,
            standardCellLayout: true,
            typeAttributes: ['tagValue']
        },
        customStatus: {
            template: cancellationPipelineStatusCell,
            standardCellLayout: true,
            typeAttributes: ['statusValue']
        },
        communicationButton: {
            template: communicationCell,
            standardCellLayout: false,
            typeAttributes: ['rowId']
        },
        customAction: {
            template: ri_CancellationPipelineActionCell,
            standardCellLayout: true,
            typeAttributes: ['rowId', 'actionButtons']
        }
    };
}
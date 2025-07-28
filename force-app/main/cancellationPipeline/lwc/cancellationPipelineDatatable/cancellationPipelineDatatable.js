/**
 * @description       : Cancellation Pipeline Datatable
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 07-28-2025
 * @last modified by  : Sumee
**/
import LightningDatatable from 'lightning/datatable';
import cancellationPipelineTagCell from './cancellationPipelineTagCell.html';
import quickActionCell from './cancellationPipelineQuickActionCell.html';
import cancellationPipelineActionCell from './cancellationPipelineActionCell.html';

export default class CancellationPipelineDatatable extends LightningDatatable {
    static customTypes = {
        customTag: {
            template: cancellationPipelineTagCell,
            standardCellLayout: true,
            typeAttributes: ['tagValue']
        },
        quickActionCell: {
            template: quickActionCell,
            standardCellLayout: true,
            typeAttributes: [
                'rowId'
            ]
        },
        customAction: {
            template: cancellationPipelineActionCell,
            standardCellLayout: true,
            typeAttributes: ['rowId', 'actionButtons']
        }
    };
}
/**
 * @description       : Cancellation Pipeline Datatable
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 08-07-2025
 * @last modified by  : Sumee
**/
import LightningDatatable from 'lightning/datatable';
import cancellationPipelineTagCell from './cancellationPipelineTagCell.html';
import cancellationPipelineStatusCell from './cancellationPipelineStatusCell.html';
import quickActionCell from './cancellationPipelineQuickActionCell.html';
import ri_CancellationPipelineActionCell from './ri_CancellationPipelineActionCell.html';
import carrierLink from './ri_carrierLink.html';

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
        quickActionCell: {
            template: quickActionCell,
            standardCellLayout: true,
            typeAttributes: [
                'rowId'
            ]
        },
        customAction: {
            template: ri_CancellationPipelineActionCell,
            standardCellLayout: true,
            typeAttributes: ['rowId', 'actionButtons']
        },
        carrierLink: {
            template: carrierLink,
            standardCellLayout: true,
            typeAttributes: [
                'carrierPortalUrl',
                'carrierDisplay',
                'policyNumber'
            ]
        }
    };
}
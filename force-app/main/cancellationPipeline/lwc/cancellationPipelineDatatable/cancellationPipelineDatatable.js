/**
 * @description       : Cancellation Pipeline Datatable
 * @author            : Sumee
 * @group             :
 * @last modified on  : 09-27-2025
 * @last modified by  : Arijeet
**/
import LightningDatatable from 'lightning/datatable';
import cancellationPipelineTagCell from './cancellationPipelineTagCell.html';
import cancellationPipelineStatusCell from './cancellationPipelineStatusCell.html';
import ri_CancellationPipelineActionCell from './ri_CancellationPipelineActionCell.html';
import carrierLink from './ri_carrierLink.html';
import communicationCell from './ri_communicationCell.html';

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
        },
        communicationButton: {
            template: communicationCell,
            standardCellLayout: false,
            typeAttributes: ['rowId']
        }
    };
}
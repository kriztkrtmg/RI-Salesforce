import LightningDatatable from 'lightning/datatable';
import teamMemberCell from './ri_TeamMemberCell.html';
import premiumScaleCell from './ri_PremiumScaleCell.html';
import nextActionCell from './ri_NextActionCell.html';

export default class Ri_MyTeamsGoalDataTable extends LightningDatatable {
    static get customTypes(){
        return {
            teamMember: {
                template: teamMemberCell,
                standardCellLayout: true,
                typeAttributes: [
                    'userName',
                    'producerEmail'
                ]
            },
            premiumScale: {
                template: premiumScaleCell,
                standardCellLayout: false,
                typeAttributes: [
                    'acquiredPremium',
                    'targetPremium',
                    'hasGoal'
                ]
            },
            goalAction: {
                template: nextActionCell,
                standardCellLayout: true,
                typeAttributes: [
                    'agencyMemberId',
                    'hasGoal',
                    'actionButtons'
                ]
            }
        }
    }
}